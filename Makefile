.PHONY: test networks

test: networks
	swift test

# A name is the start of the file's SHA-256.
networks: Networks/nn-1111cefa1111.nnue Networks/nn-37f18f62d772.nnue

Networks/%.nnue:
	mkdir -p Networks
	curl -fsSL -o $@.part https://tests.stockfishchess.org/api/nn/$*.nnue
	shasum -a 256 $@.part | grep -q "^$(*:nn-%=%)"
	mv $@.part $@
