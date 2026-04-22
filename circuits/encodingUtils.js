function byteToHex(number) {
    return (number & 0xFF).toString(16).padStart(2, '0');
}

function hexToByte(hexString) {
    return parseInt(hexString, 16);
}

function decodePositionsInt(hexstring) {
    let numbers = [];
    for (let i = 0; i < hexstring.length; i = i + 4) {
        let bytePair1 = hexToByte(hexstring[i] + hexstring[i + 1]);
        let bytePair2 = hexToByte(hexstring[i + 2] + hexstring[i + 3]);
        numbers.push({ y: bytePair1, x: bytePair2 });
    }
    return numbers;
}

function encodePositionsHexString(positions) {
    let hexString = '';
    for (let i = 0; i < positions.length; i++) {
        const x = positions[i].x || 0;
        const y = positions[i].y || 0;
        const safeX = Math.min(255, Math.max(0, x)) & 0xFF;
        const safeY = Math.min(255, Math.max(0, y)) & 0xFF;
        const pairHex = byteToHex(safeY) + byteToHex(safeX);
        hexString = pairHex + hexString;
    }
    return hexString;
}

function decodeSlot1(hexString) {
    const positions = decodePositionsInt(hexString.substring(6, 67)).reverse();
    return { positions };
}

function encodeSlot1(posPairs) {
    const thepositions = encodePositionsHexString(posPairs);
    return "0x" + String(thepositions).padStart(64, '0');
}

function decodeSlot2(hexString) {
    const positions = decodePositionsInt(hexString.substring(54, 67)).reverse();
    const rules = [hexString.substring(30, 54), hexString.substring(6, 30)];
    return { positions, rules };
}

function encodeSlot2(rule1, rule2, posPairs) {
    const thepositions = encodePositionsHexString(posPairs);
    const fullEncoding = rule2 + rule1 + thepositions;
    return "0x" + String(fullEncoding).padStart(64, '0');
}

function decodeSlot3(hexString) {
    const positions = decodePositionsInt(hexString.substring(58, 67)).reverse();
    const rules = [hexString.substring(34, 58), hexString.substring(10, 34)];
    const color = parseInt(hexString[3], 16);
    const additionalValues = {
        value3: hexToByte(hexString[4] + hexString[5]),
        value2: hexToByte(hexString[6] + hexString[7]),
        value1: hexToByte(hexString[8] + hexString[9])
    };
    return { positions, rules, additionalValues, color };
}

function encodeSlot3(rule3, rule4, posPairs, additionalValues, color) {
    if (color < 1 || color > 16 || !Number.isInteger(color)) {
        throw new Error(`Color must be an integer between 1 and 16, got: ${color}`);
    }
    const thepositions = encodePositionsHexString(posPairs);
    const additionalValuesString = byteToHex(additionalValues[2]) + byteToHex(additionalValues[1]) + byteToHex(additionalValues[0]);
    const colorHex = color.toString(16);
    const fullEncoding = colorHex + additionalValuesString + rule4 + rule3 + thepositions;
    return "0x" + String(fullEncoding).padStart(64, '0');
}

module.exports = {
    byteToHex,
    hexToByte,
    decodePositionsInt,
    encodePositionsHexString,
    decodeSlot1,
    encodeSlot1,
    decodeSlot2,
    encodeSlot2,
    decodeSlot3,
    encodeSlot3
};
