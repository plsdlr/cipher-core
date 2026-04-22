const path = require('path');
const { deriveSecretScalar } = require("@zk-kit/eddsa-poseidon");
const { poseidonEncrypt } = require("@zk-kit/poseidon-cipher");
const { Circomkit } = require("circomkit");
const { keyGeneration, genEcdhSharedKey } = require("./cryptoUtils");
const { encodeSlot1, encodeSlot2, encodeSlot3 } = require('./encodingUtils.js');

process.chdir(__dirname);

const CIRCOMLIB = path.resolve(__dirname, './node_modules/circomlib/circuits');

async function initTransferCircuit() {
    const circomkit = new Circomkit({
        protocol: 'groth16',
        include: [CIRCOMLIB]
    });
    await circomkit.compile('ecdh-poseidon-key-derivation-cipher-transfer', {
        file: 'ecdh-poseidon-cipher',
        template: 'EcdhPoseidonCipherKeyDerivationTransfer',
        params: [],
        pubs: ["newComputedCipherText", "oldComputedCipherText", "newReciverPublicKey", "newNonce", "myPublicKey"]
    });
    return circomkit;
}

async function initRecipherCircuit() {
    const circomkit = new Circomkit({
        protocol: 'groth16',
        include: [CIRCOMLIB]
    });
    await circomkit.compile('add-new-data-encrypt-with-check', {
        file: 'verification-encoded-data',
        template: 'AddNewDataEncryptWithOptionalCheck',
        params: [],
        pubs: ["newComputedCipherText", "oldComputedCipherText", "newReciverPublicKey", "newNonce", "myPublicKey", "enableOneValueCheck"]
    });
    return circomkit;
}

async function main() {
    const positions = [
        { x: 13, y: 20 }, { x: 30, y: 40 }, { x: 50, y: 60 }, { x: 70, y: 80 }, { x: 90, y: 100 },
        { x: 110, y: 120 }, { x: 130, y: 140 }, { x: 150, y: 160 }, { x: 170, y: 180 }, { x: 190, y: 200 },
        { x: 210, y: 220 }, { x: 230, y: 240 }, { x: 250, y: 255 }, { x: 240, y: 230 }, { x: 220, y: 210 },
        { x: 200, y: 190 }, { x: 188, y: 170 }, { x: 160, y: 150 }, { x: 140, y: 130 }, { x: 120, y: 110 }
    ];
    const color = 7;
    const additionalValues = [6, 1, 20]; // [PusherSlowness, CleanerSlowness, RectangleCount]
    const rulesets = [
        "ff0801000200000800ff0800",
        "ff0201ff0801000400000200",
        "ff0000ff0801000000000200",
        "ff0401000800ff0200000400"
    ];

    const Slot1 = encodeSlot1(positions.slice(0, 15));
    const Slot2 = encodeSlot2(rulesets[0], rulesets[1], positions.slice(15, 18));
    const Slot3 = encodeSlot3(rulesets[2], rulesets[3], positions.slice(18, 20), additionalValues, color);

    const alice = keyGeneration();
    const bob = keyGeneration();
    const carol = keyGeneration();

    const firstMessage = [Slot1, Slot2, Slot3].map(x => BigInt(x));
    const deriveSecretScalarPrivKey = deriveSecretScalar(alice[0]);

    // --- Mint ---
    console.log("Generating mint proof...");
    let ecdhOld = genEcdhSharedKey(alice[0], alice[1]);
    let nonceOld = BigInt(5);
    const ciphertextFirstMessage = poseidonEncrypt(firstMessage, [ecdhOld[0], ecdhOld[1]], nonceOld);

    const recipherCircuit = await initRecipherCircuit();

    await recipherCircuit.prove('add-new-data-encrypt-with-check', 'minting', {
        myPrivateKey: deriveSecretScalarPrivKey.toString(),
        oldSenderPublicKey: [alice[1][0].toString(), alice[1][1].toString()],
        newReciverPublicKey: [alice[1][0].toString(), alice[1][1].toString()],
        oldResultKey: [ecdhOld[0].toString(), ecdhOld[1].toString()],
        newResultKey: [ecdhOld[0].toString(), ecdhOld[1].toString()],
        oldMessage: firstMessage.map(x => x.toString()),
        newMessage: firstMessage.map(x => x.toString()),
        oldComputedCipherText: ciphertextFirstMessage.map(x => x.toString()),
        newComputedCipherText: ciphertextFirstMessage.map(x => x.toString()),
        oldNonce: nonceOld.toString(),
        newNonce: nonceOld.toString(),
        myPublicKey: [alice[1][0].toString(), alice[1][1].toString()],
        enableOneValueCheck: "0"
    });
    console.log("PASSED: Mint proof generated");

    // --- Transfer ---
    console.log("Generating transfer proof...");
    const transferCircuit = await initTransferCircuit();
    const secondMessage = firstMessage;
    let ecdhNew = genEcdhSharedKey(alice[0], bob[1]);
    let nonceNew = BigInt(6);
    const ciphertextSecondMessage = poseidonEncrypt(secondMessage, [ecdhNew[0], ecdhNew[1]], nonceNew);

    await transferCircuit.prove('ecdh-poseidon-key-derivation-cipher-transfer', 'transfer_with_recipherMint_before', {
        myPrivateKey: deriveSecretScalarPrivKey.toString(),
        oldSenderPublicKey: [alice[1][0].toString(), alice[1][1].toString()],
        newReciverPublicKey: [bob[1][0].toString(), bob[1][1].toString()],
        oldResultKey: [ecdhOld[0].toString(), ecdhOld[1].toString()],
        newResultKey: [ecdhNew[0].toString(), ecdhNew[1].toString()],
        oldMessage: firstMessage.map(x => x.toString()),
        newMessage: secondMessage.map(x => x.toString()),
        oldComputedCipherText: ciphertextFirstMessage.map(x => x.toString()),
        newComputedCipherText: ciphertextSecondMessage.map(x => x.toString()),
        oldNonce: nonceOld.toString(),
        newNonce: nonceNew.toString(),
        myPublicKey: [alice[1][0].toString(), alice[1][1].toString()]
    });
    console.log("PASSED: Transfer proof generated");

    // --- Recipher ---
    console.log("Generating recipher proof...");
    const Slot3Modified = encodeSlot3(rulesets[2], rulesets[2], positions.slice(18, 20), additionalValues, color);
    const thirdMessage = [Slot1, Slot2, Slot3Modified].map(x => BigInt(x));
    const deriveSecretScalarPrivKeyBob = deriveSecretScalar(bob[0]);

    ecdhOld = genEcdhSharedKey(bob[0], alice[1]);
    ecdhNew = genEcdhSharedKey(bob[0], bob[1]);
    nonceOld = nonceNew;
    nonceNew = BigInt(7);

    const ciphertextOldForBob = poseidonEncrypt(secondMessage, [ecdhOld[0], ecdhOld[1]], nonceOld);
    const ciphertextThirdMessage = poseidonEncrypt(thirdMessage, [ecdhNew[0], ecdhNew[1]], nonceNew);

    await recipherCircuit.prove('add-new-data-encrypt-with-check', 'recipher', {
        myPrivateKey: deriveSecretScalarPrivKeyBob.toString(),
        oldSenderPublicKey: [alice[1][0].toString(), alice[1][1].toString()],
        newReciverPublicKey: [bob[1][0].toString(), bob[1][1].toString()],
        oldResultKey: [ecdhOld[0].toString(), ecdhOld[1].toString()],
        newResultKey: [ecdhNew[0].toString(), ecdhNew[1].toString()],
        oldMessage: secondMessage.map(x => x.toString()),
        newMessage: thirdMessage.map(x => x.toString()),
        oldComputedCipherText: ciphertextOldForBob.map(x => x.toString()),
        newComputedCipherText: ciphertextThirdMessage.map(x => x.toString()),
        oldNonce: nonceOld.toString(),
        newNonce: nonceNew.toString(),
        myPublicKey: [bob[1][0].toString(), bob[1][1].toString()],
        enableOneValueCheck: "1"
    });
    console.log("PASSED: Recipher proof generated");

    // --- Transfer without recipher ---
    console.log("Generating transfer-without-recipher proof...");
    ecdhOld = genEcdhSharedKey(bob[0], alice[1]);
    ecdhNew = genEcdhSharedKey(bob[0], carol[1]);
    const ciphertextForCarol = poseidonEncrypt(secondMessage, [ecdhNew[0], ecdhNew[1]], nonceNew);

    await transferCircuit.prove('ecdh-poseidon-key-derivation-cipher-transfer', 'transfer_without_recipher', {
        myPrivateKey: deriveSecretScalarPrivKeyBob.toString(),
        oldSenderPublicKey: [alice[1][0].toString(), alice[1][1].toString()],
        newReciverPublicKey: [carol[1][0].toString(), carol[1][1].toString()],
        oldResultKey: [ecdhOld[0].toString(), ecdhOld[1].toString()],
        newResultKey: [ecdhNew[0].toString(), ecdhNew[1].toString()],
        oldMessage: secondMessage.map(x => x.toString()),
        newMessage: secondMessage.map(x => x.toString()),
        oldComputedCipherText: ciphertextOldForBob.map(x => x.toString()),
        newComputedCipherText: ciphertextForCarol.map(x => x.toString()),
        oldNonce: nonceOld.toString(),
        newNonce: nonceNew.toString(),
        myPublicKey: [bob[1][0].toString(), bob[1][1].toString()]
    });
    console.log("PASSED: Transfer-without-recipher proof generated");
}

main().then(() => process.exit(0)).catch(err => { console.error(err); process.exit(1); });
