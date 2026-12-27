#include "CStockfish.h"

#include <cstring>
#include <mutex>
#include <sstream>
#include <string>
#include <vector>

#include "Stockfish/src/bitboard.h"
#include "Stockfish/src/engine.h"
#include "Stockfish/src/misc.h"
#include "Stockfish/src/position.h"
#include "Stockfish/src/tune.h"
#include "Stockfish/src/uci.h"

using namespace Stockfish;

namespace {

constexpr auto StartFEN = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1";

template<std::size_t N>
void copy(std::string_view text, char (&target)[N]) {
    const auto length = std::min(text.size(), N - 1);
    std::memcpy(target, text.data(), length);
    target[length] = '\0';
}

void set_score(const Score& score, sf_result& result) {
    std::istringstream text(UCIEngine::format_score(score));
    std::string        unit;
    text >> unit >> result.score;
    result.is_mate = unit == "mate";
}

}  // namespace

struct sf_engine {
    Engine engine;
};

sf_engine* sf_create(const char* big_network, const char* small_network, int threads, int hash_megabytes) {
    static std::once_flag once;
    std::call_once(once, [] {
        Bitboards::init();
        Position::init();
    });

    auto* wrapper = new sf_engine();
    auto& options = wrapper->engine.get_options();
    options["EvalFile"]      = std::string(big_network);
    options["EvalFileSmall"] = std::string(small_network);
    options["Threads"]       = std::to_string(threads);
    options["Hash"]          = std::to_string(hash_megabytes);
    return wrapper;
}

void sf_destroy(sf_engine* engine) { delete engine; }

void sf_clear(sf_engine* engine) { engine->engine.search_clear(); }

void sf_stop(sf_engine* engine) { engine->engine.stop(); }

sf_result sf_search(sf_engine* wrapper, const char* moves, sf_limits limits) {
    auto& engine = wrapper->engine;
    engine.wait_for_search_finished();

    sf_result result{};
    engine.set_on_update_no_moves([&](const Engine::InfoShort& info) { set_score(info.score, result); });
    engine.set_on_update_full([&](const Engine::InfoFull& info) {
        // A bound is only a guess on the way to the score.
        if (!info.bound.empty())
            return;
        set_score(info.score, result);
        result.depth = info.depth;
        copy(info.pv, result.line);
    });
    engine.set_on_iter([](const Engine::InfoIter&) {});
    engine.set_on_bestmove([&](std::string_view best, std::string_view) {
        result.found = best != "(none)" && best != "0000";
        copy(best, result.best_move);
    });

    auto& options                = engine.get_options();
    options["UCI_LimitStrength"] = std::string(limits.elo > 0 ? "true" : "false");
    if (limits.elo > 0)
        options["UCI_Elo"] = std::to_string(limits.elo);

    std::istringstream       stream(moves);
    std::vector<std::string> list;
    for (std::string move; stream >> move;)
        list.push_back(move);
    engine.set_position(StartFEN, list);

    Search::LimitsType search;
    search.startTime = now();
    search.depth     = limits.depth;
    search.movetime  = limits.milliseconds;
    engine.go(search);
    engine.wait_for_search_finished();
    return result;
}
