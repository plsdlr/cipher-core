const path = require('path');
const assert = require('node:assert');
const { Circomkit } = require("circomkit");
const { deriveSecretScalar } = require("@zk-kit/eddsa-poseidon");
const { poseidonEncrypt } = require("@zk-kit/poseidon-cipher");
const { keyGeneration, genEcdhSharedKey, readJsonFromPath } = require("../cryptoUtils");

process.chdir(path.join(__dirname, '..'));

async function initCircom() {
    const circomkit = new Circomkit({
        protocol: 'groth16',
        include: [path.resolve(__dirname, '../node_modules/circomlib/circuits')]
    });

    await circomkit.compile('ecdh-poseidon-key-derivation-cipher-transfer', {
        file: 'ecdh-poseidon-cipher',
        template: 'EcdhPoseidonCipherKeyDerivationTransfer',
        params: [],
        pubs: [
            "newComputedCipherText",
            "oldComputedCipherText",
            "newReciverPublicKey",
            "newNonce",
            "myPublicKey"
        ]
    });

    return circomkit;
}

async function main() {
    const circomkit = await initCircom();

    const key1Sender = keyGeneration();
    const key2PrevOwner = keyGeneration();
    const key3Reciver = keyGeneration();

    const deriveSecretScalarPrivKey = deriveSecretScalar(key1Sender[0]);

    const ecdhOld = genEcdhSharedKey(key1Sender[0], key2PrevOwner[1]);
    const nonceOld = BigInt(5);
    const message = [100n, 50n, 150n];
    const ciphertextOld = poseidonEncrypt(message, [ecdhOld[0], ecdhOld[1]], nonceOld);

    const ecdhNew = genEcdhSharedKey(key1Sender[0], key3Reciver[1]);
    const nonceNew = BigInt(6);
    const ciphertextNew = poseidonEncrypt(message, [ecdhNew[0], ecdhNew[1]], nonceNew);

    const input = {
        myPrivateKey: deriveSecretScalarPrivKey.toString(),
        oldSenderPublicKey: [key2PrevOwner[1][0].toString(), key2PrevOwner[1][1].toString()],
        newReciverPublicKey: [key3Reciver[1][0].toString(), key3Reciver[1][1].toString()],
        oldResultKey: [ecdhOld[0].toString(), ecdhOld[1].toString()],
        newResultKey: [ecdhNew[0].toString(), ecdhNew[1].toString()],
        oldMessage: message.map(x => x.toString()),
        newMessage: message.map(x => x.toString()),
        oldComputedCipherText: ciphertextOld.map(x => x.toString()),
        newComputedCipherText: ciphertextNew.map(x => x.toString()),
        oldNonce: nonceOld.toString(),
        newNonce: nonceNew.toString(),
        myPublicKey: [key1Sender[1][0].toString(), key1Sender[1][1].toString()]
    };

    await circomkit.prove('ecdh-poseidon-key-derivation-cipher-transfer', 'my_input', input);
    console.log("Proof generated");

    const values = readJsonFromPath("./build/ecdh-poseidon-key-derivation-cipher-transfer/my_input/public.json");
    assert(values[0], ciphertextOld[0].toString());
    console.log("Output signal matches offchain calculation");
}

main().then(() => process.exit(0)).catch(err => { console.error(err); process.exit(1); });
