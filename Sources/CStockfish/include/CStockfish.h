#ifndef CSTOCKFISH_H
#define CSTOCKFISH_H

#include <stdbool.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct sf_engine sf_engine;

typedef struct {
    bool found;
    char best_move[8];
    /// For the side to move, in centipawns or in moves to mate.
    int score;
    bool is_mate;
    int depth;
    /// Moves separated by spaces.
    char line[1024];
} sf_result;

typedef struct {
    /// The rating to play at, or 0 for full strength.
    int elo;
    /// The search ends at whichever comes first. 0 is no limit.
    int depth;
    int milliseconds;
} sf_limits;

/// Both paths must point to the networks this version was made for: Stockfish
/// ends the whole process when they do not load.
sf_engine *sf_create(const char *big_network, const char *small_network, int threads, int hash_megabytes);
void sf_destroy(sf_engine *engine);

/// Forgets what earlier searches found.
void sf_clear(sf_engine *engine);

/// Searches the position after these moves, separated by spaces, from the start
/// position. Returns when it is done.
sf_result sf_search(sf_engine *engine, const char *moves, sf_limits limits);

/// Ends the search early. May be called from any thread.
void sf_stop(sf_engine *engine);

#ifdef __cplusplus
}
#endif

#endif
