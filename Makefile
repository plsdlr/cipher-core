.PHONY: install build build-circuits build-contracts test generate-proofs clean

install:
	cd circuits && npm install
	cd contracts && forge install

build: build-circuits build-contracts

build-circuits:
	cd circuits && node scripts/buildEcdhPoseidonKeyDerivation.js
	cd circuits && node scripts/buildAddNewDataEncryptWithCheck.js

build-contracts:
	cd contracts && forge build

test:
	cd contracts && forge test

generate-proofs:
	cd circuits && node generateProofData.js

clean:
	rm -rf circuits/build
	cd contracts && forge clean
