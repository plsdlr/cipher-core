const path = require('path');
const assert = require('node:assert');
const { Circomkit } = require("circomkit");
const { keyGeneration, genEcdhSharedKey } = require("../cryptoUtils");
const { deriveSecretScalar } = require("@zk-kit/eddsa-poseidon");
const { poseidonEncrypt } = require("@zk-kit/poseidon-cipher");

process.chdir(path.join(__dirname, '..'));

async function main() {
    const circomkit = new Circomkit({
        protocol: 'groth16',
        include: [path.resolve(__dirname, '../node_modules/circomlib/circuits')]
    });

    const slot1 = "0x0000d2dce6f0fffaf0e6dcd2c8beb4aaa0968c82786e645a50463c32281e140a";
    const slot2 = "0x0000ff0201ff0801000400000200ff0801000200000800ff080096a0aab4bec8";
    const slot3 = "0x060f0a05ff0401000800ff0200000400ff0000ff08010000000002006e78828c";
    const oldMessage = [slot1, slot2, slot3].map(x => BigInt(x));

    console.log("Compiling circuit...");
    await circomkit.compile('add-new-data-encrypt-with-check', {
        file: 'verification-encoded-data',
        template: 'AddNewDataEncryptWithOptionalCheck',
        params: [],
        pubs: [
            "newComputedCipherText",
            "oldComputedCipherText",
            "newReciverPublicKey",
            "newNonce",
            "myPublicKey",
            "enableOneValueCheck"
        ]
    });
    console.log("Circuit compiled\n");

    let passCount = 0;
    let failCount = 0;

    // Test: Multiple changes with check disabled (should pass)
    try {
        const key1Sender = keyGeneration();
        const key2PrevOwner = keyGeneration();
        const key3Reciver = keyGeneration();
        const deriveSecretScalarPrivKey = deriveSecretScalar(key1Sender[0]);

        const ecdhOld = genEcdhSharedKey(key1Sender[0], key2PrevOwner[1]);
        const nonceOld = BigInt(5);
        const ciphertextOld = poseidonEncrypt(oldMessage, [ecdhOld[0], ecdhOld[1]], nonceOld);

        const slot1Modified = "0x0000d2dce6f0fffaf0e6dcd2c8beb4aaa0968c82786e645a50463c32281e0b0c";
        const slot3Modified = "0x070e0a05ff0401000800ff0200000400ff0000ff08010000000002006e78828c";
        const newMessage = [slot1Modified, slot2, slot3Modified].map(x => BigInt(x));

        const ecdhNew = genEcdhSharedKey(key1Sender[0], key3Reciver[1]);
        const nonceNew = BigInt(6);
        const ciphertextNew = poseidonEncrypt(newMessage, [ecdhNew[0], ecdhNew[1]], nonceNew);

        const input = {
            myPrivateKey: deriveSecretScalarPrivKey.toString(),
            oldSenderPublicKey: [key2PrevOwner[1][0].toString(), key2PrevOwner[1][1].toString()],
            newReciverPublicKey: [key3Reciver[1][0].toString(), key3Reciver[1][1].toString()],
            oldResultKey: [ecdhOld[0].toString(), ecdhOld[1].toString()],
            newResultKey: [ecdhNew[0].toString(), ecdhNew[1].toString()],
            oldMessage: oldMessage.map(x => x.toString()),
            newMessage: newMessage.map(x => x.toString()),
            oldComputedCipherText: ciphertextOld.map(x => x.toString()),
            newComputedCipherText: ciphertextNew.map(x => x.toString()),
            oldNonce: nonceOld.toString(),
            newNonce: nonceNew.toString(),
            myPublicKey: [key1Sender[1][0].toString(), key1Sender[1][1].toString()],
            enableOneValueCheck: "0"
        };

        await circomkit.prove('add-new-data-encrypt-with-check', 'my_input', input);
        console.log("PASSED: Multiple changes allowed when check disabled");
        passCount++;
    } catch (error) {
        console.log("FAILED:", error.message.split('\n')[0]);
        failCount++;
    }

    console.log(`\nPassed: ${passCount} | Failed: ${failCount}`);
}

main().then(() => process.exit(0)).catch(err => { console.error(err); process.exit(1); });
