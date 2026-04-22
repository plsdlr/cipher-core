pragma circom 2.0.0;

include "bitify.circom";

// somehow the circomkit tau detection dosent work for this template propperly sometimes
// needs a manual setup with bigger tau
// npx circomkit setup verification-encoded-data /home/p/dev-projects/circomKeyGen/circomCircut/ptau/powersOfTau28_hez_final_11.ptau
include "comparators.circom";
include "poseidon-cipher.circom";
include "ecdh-poseidon-cipher.circom";

/*
 * Simple equality check - checks if a signal equals a value from an array
 */
template CheckEqualToValue() {
    signal input in;
    signal input val;
    signal output out;
    
    // Calculate the difference
    signal diff <== in - val;
    
    // Use IsZero to check if difference is zero
    component isz = IsZero();
    isz.in <== diff;
    out <== isz.out;
}

/*
 * IsInSet template - checks if input is in a set of values
 */
template IsInSet(n) {
    signal input in;
    signal input vals[n];
    signal output out;
    
    // Initialize components to check equality with each value
    component eqs[n];
    signal sums[n+1];
    sums[0] <== 0;
    
    // Check equality with each value in the set
    for (var i = 0; i < n; i++) {
        eqs[i] = CheckEqualToValue();
        eqs[i].in <== in;
        eqs[i].val <== vals[i];
        sums[i+1] <== sums[i] + eqs[i].out;
    }
    
    // out is 1 if in is equal to at least one value in vals
    component isNonZero = IsZero();
    isNonZero.in <== sums[n];
    out <== 1 - isNonZero.out;
}

template verifyRulesets() {
    signal input colorValues[8];    // 2 rulesets * 4 rules
    signal input directionValues[8]; // 2 rulesets * 4 rules
    signal input stateValues[8];    // 2 rulesets * 4 rules

    // log("colorValues",colorValues[0]);
    // log("colorValues",colorValues[1]);
    // log("colorValues",colorValues[2]);
    // log("colorValues",colorValues[3]);
    // log("colorValues",colorValues[4]);
    // log("colorValues",colorValues[5]);
    // log("colorValues",colorValues[6]);
    // log("colorValues",colorValues[7]);


    // log("directionValues",directionValues[0]);
    // log("directionValues",directionValues[1]);
    // log("directionValues",directionValues[2]);
    // log("directionValues",directionValues[3]);
    // log("directionValues",directionValues[4]);
    // log("directionValues",directionValues[5]);
    // log("directionValues",directionValues[6]);
    // log("directionValues",directionValues[7]);

    // log("stateValues",stateValues[0]);
    // log("stateValues",stateValues[1]);
    // log("stateValues",stateValues[2]);
    // log("stateValues",stateValues[3]);
    // log("stateValues",stateValues[4]);
    // log("stateValues",stateValues[5]);
    // log("stateValues",stateValues[6]);
    // log("stateValues",stateValues[7]);

    signal output isValid; // Add output signal

    component colorCheckers[8];
    signal colorVals[2];
    colorVals[0] <== 0;
    colorVals[1] <== 255;
    
    // For each direction value (must be 2, 4, or 8)
    component directionCheckers[8];
    signal directionVals[4];
    directionVals[0] <== 2;
    directionVals[1] <== 4;
    directionVals[2] <== 8;
    directionVals[3] <== 0;
    
    // For each state value (must be 0 or 1)
    component stateCheckers[8];
    signal stateVals[2];
    stateVals[0] <== 0;
    stateVals[1] <== 1;
    
    // Validate all values
    for (var i = 0; i < 8; i++) {
        // Check color values
        colorCheckers[i] = IsInSet(2);
        colorCheckers[i].in <== colorValues[i];
        colorCheckers[i].vals[0] <== colorVals[0];
        colorCheckers[i].vals[1] <== colorVals[1];
        colorCheckers[i].out === 1; // Must be in the set
        
        //Check direction values
        directionCheckers[i] = IsInSet(4);
        directionCheckers[i].in <== directionValues[i];
        directionCheckers[i].vals[0] <== directionVals[0];
        directionCheckers[i].vals[1] <== directionVals[1];
        directionCheckers[i].vals[2] <== directionVals[2];
        directionCheckers[i].vals[3] <== directionVals[3];
        directionCheckers[i].out === 1; // Must be in the set
        
        //Check state values
        stateCheckers[i] = IsInSet(2);
        stateCheckers[i].in <== stateValues[i];
        stateCheckers[i].vals[0] <== stateVals[0];
        stateCheckers[i].vals[1] <== stateVals[1];
        stateCheckers[i].out === 1; // Must be in the set
    }

    isValid <== 1; // If execution reaches here, all validations passed


}


template ExtractRulesets(starterBit) {
    signal input bitifyedNumber[254];

    signal output colorValues[8];    // 2 rulesets * 4 rules
    signal output directionValues[8]; // 2 rulesets * 4 rules
    signal output stateValues[8];    // 2 rulesets * 4 rules
    signal output fullRules[8];      // Complete 24-bit rules (state + direction*256 + color*65536)

        // Extract ruleset values
    for (var rs = 0; rs < 2; rs++) {
        var rulesetStartBit = starterBit + (rs * 96); // 48 or 144

        for (var rule = 0; rule < 4; rule++) {
            var ruleStartBit = rulesetStartBit + (rule * 24);
            var idx = rs * 4 + rule;

            // Extract color (first byte)
            var stateValue = 0;
            for (var b = 0; b < 8; b++) {
                stateValue +=  bitifyedNumber[ruleStartBit + b] * (1 << b);
            }

            // Extract direction (second byte)
            var directionValue = 0;
            for (var b = 0; b < 8; b++) {
                directionValue +=  bitifyedNumber[ruleStartBit + 8 + b] * (1 << b);
            }

            // Extract state (third byte)
            var colorValue = 0;
            for (var b = 0; b < 8; b++) {
                colorValue +=  bitifyedNumber[ruleStartBit + 16 + b] * (1 << b);
            }

            // Store extracted values
            colorValues[idx] <== colorValue;
            directionValues[idx] <== directionValue;
            stateValues[idx] <== stateValue;

            // Also store complete 24-bit rule
            fullRules[idx] <== stateValue + (directionValue * 256) + (colorValue * 65536);
        }
    }

}


/*
 * ExtractPositions
 *
 * Extracts position pairs (x,y coordinates) from a slot's bit array starting at bit 0
 * numPairs: number of position pairs to extract
 * Returns an array of coordinates: [x0, y0, x1, y1, ..., xN, yN]
 */
template ExtractPositions(numPairs) {
    signal input slotBits[254];
    signal output positions[numPairs * 2];  // x,y for each pair

    for (var i = 0; i < numPairs; i++) {
        var bitOffset = i * 16;  // Each position pair uses 16 bits (8 for x, 8 for y)

        // Extract X coordinate (8 bits)
        var xValue = 0;
        for (var b = 0; b < 8; b++) {
            xValue += slotBits[bitOffset + b] * (1 << b);
        }
        positions[i * 2] <== xValue;

        // Extract Y coordinate (8 bits)
        var yValue = 0;
        for (var b = 0; b < 8; b++) {
            yValue += slotBits[bitOffset + 8 + b] * (1 << b);
        }
        positions[i * 2 + 1] <== yValue;
    }
}


/*
 * Turmite Slot 2 Validation Circuit
 * 
 * This circuit validates the second slot containing:
 * - 3 position pairs (48 bits)
 * - ruleset 1 (96 bits, starting at bit 48)
 * - ruleset 2 (96 bits, starting at bit 144)
 * 
 * Total: 240 bits
 */

template VerifyTurmiteSlot2() {
    // Input for the second slot
    signal input slot2;
    signal output isValid;
    
    // Convert slot2 to bits
    component slot2Bits = Num2Bits(254);
    slot2Bits.in <== slot2;

    // Verify higher bits (240+) are all zeros
    for (var i = 240; i < 254; i++) {
        slot2Bits.out[i] === 0;
    }
    
    
    // Extract positions from bits 0-47
    for (var i = 0; i < 3; i++) {
        var xStartBit = i * 16;
        var yStartBit = i * 16 + 8;
        
        // Calculate x value (8 bits)
        var xValue = 0;
        for (var b = 0; b < 8; b++) {
            xValue += slot2Bits.out[xStartBit + b] * (1 << b);
        }
        
        // Calculate y value (8 bits)
        var yValue = 0;
        for (var b = 0; b < 8; b++) {
            yValue += slot2Bits.out[yStartBit + b] * (1 << b);
        }
    }
    
    component extractRules = ExtractRulesets(48);

    extractRules.bitifyedNumber <== slot2Bits.out;
    
    component verifyrulesets = verifyRulesets();

    verifyrulesets.colorValues <== extractRules.colorValues;
    verifyrulesets.stateValues <== extractRules.stateValues;
    verifyrulesets.directionValues <== extractRules.directionValues;

    verifyrulesets.isValid === 1;

    // Extract rulesets for output
    // signal output rulesets[2][4][3]; // [ruleset][rule][component]
    
    // for (var rs = 0; rs < 2; rs++) {
    //     for (var rule = 0; rule < 4; rule++) {
    //         var idx = rs * 4 + rule;
    //         rulesets[rs][rule][0] <== colorValues[idx];
    //         rulesets[rs][rule][1] <== directionValues[idx];
    //         rulesets[rs][rule][2] <== stateValues[idx];
    //     }
    // }
    isValid <== 1;
}

template VerifyTrumiteSlot3() {
    signal input slot3;
    signal output isValid;

    component slot3Bits = Num2Bits(254);
    slot3Bits.in <== slot3;

    //verify that the higher bits (252-253) are all zeros
    for (var i = 252; i < 254; i++) {
        slot3Bits.out[i] === 0;
    }

    // Extract color value from bits 248-251 (4 bits = nibble)
    var colorValue = 0;
    for (var b = 0; b < 4; b++) {
        colorValue += slot3Bits.out[248 + b] * (1 << b);
    }

    // Validate color is in range 1-16
    component colorInRange = IsInSet(16);
    colorInRange.in <== colorValue;
    signal validColors[16];
    for (var i = 0; i < 16; i++) {
        validColors[i] <== i + 1; // Values 1 through 16
    }
    colorInRange.vals <== validColors;
    colorInRange.out === 1; // Must be in valid range
                                            
    component extractRules = ExtractRulesets(32);


    extractRules.bitifyedNumber <== slot3Bits.out;
    
    component verifyrulesets = verifyRulesets();

    verifyrulesets.colorValues <== extractRules.colorValues;
    verifyrulesets.stateValues <== extractRules.stateValues;
    verifyrulesets.directionValues <== extractRules.directionValues;

    verifyrulesets.isValid === 1;


    for (var i = 28; i < 31; i++) {
        var byteValue = 0;
        var startBit = i * 8;
        
        for (var b = 0; b < 8; b++) {
            byteValue += slot3Bits.out[startBit + b] * (1 << b);
        }
        
        // Explicit range check (redundant but good for documentation)
        // In Circom 2.0, the bit decomposition from Num2Bits already ensures 
        // that each byte is in range 0-255, since we're only using 8 bits.
        // But to be explicit about our intention, we can add a comment:
        
        // Each byte must be in range 0-255 
        // (guaranteed by using exactly 8 bits from Num2Bits output)
        assert(byteValue < 256);
    }

    isValid <== 1; 

}


template VerifyTurmiteSlot1() {
    // Input for the first 240-bit slot containing 15 position pairs
    signal input slot1;
    signal output isValid;
    
    // Convert slot1 to bits using Circomlib's Num2Bits
    component slot1Bits = Num2Bits(254);
    slot1Bits.in <== slot1;

    // Verify higher bits (240+) are all zeros
    for (var i = 240; i < 254; i++) {
        slot1Bits.out[i] === 0;
    }
    
    for (var i = 0; i < 30; i++) {
        var byteValue = 0;
        var startBit = i * 8;
        
        for (var b = 0; b < 8; b++) {
            byteValue += slot1Bits.out[startBit + b] * (1 << b);
        }
        
        // Explicit range check (redundant but good for documentation)
        // In Circom 2.0, the bit decomposition from Num2Bits already ensures 
        // that each byte is in range 0-255, since we're only using 8 bits.
        // But to be explicit about our intention, we can add a comment:
        
        // Each byte must be in range 0-255 
        // (guaranteed by using exactly 8 bits from Num2Bits output)
        assert(byteValue < 256);
    }

    isValid <== 1;
    
}


template ValidateTurmitePositions() {
    signal input slot1;
    signal input slot2;
    signal input slot3;
    
    //Verify slot 1 (15 position pairs)
    component verifier1 = VerifyTurmiteSlot1();
    verifier1.slot1 <== slot1;
    
    // Verify slot 2 (3 position pairs + 2 rulesets)
    component verifier2 = VerifyTurmiteSlot2();
    verifier2.slot2 <== slot2;

    //Verify slot 3 (2 position pairs + 2 rulesets + 3 additional values)
    component verifier3 = VerifyTrumiteSlot3();
    verifier3.slot3 <== slot3;

    verifier1.isValid === 1;
    verifier2.isValid === 1;
    verifier3.isValid === 1;
    
}


template AddNewDataEncrypt() {
    signal input slot1;
    signal input slot2;
    signal input slot3;
    signal input nonce;

    // input signals for ecdh
    signal input myPrivateKey;
    signal input myPublicKey[2];

    /// the shared computed key from offchain computation
    signal input resultKey[2];
    signal input computedCipherText[4];

    // check if slots are right
    component validateSlots = ValidateTurmitePositions();
    validateSlots.slot1 <== slot1;
    validateSlots.slot2 <== slot2;
    validateSlots.slot3 <== slot3;

    // initalizing the template with one signal
    component ecdhPoseidonEncrypt = EcdhPoseidonEncrypt(); 

    ecdhPoseidonEncrypt.myPrivateKey <== myPrivateKey;
    /// we are generating an encryption key with our priv and public
    ecdhPoseidonEncrypt.reciverPublicKey <== myPublicKey;
    ecdhPoseidonEncrypt.resultKey <== resultKey;

    ecdhPoseidonEncrypt.nonce <== nonce;
    ecdhPoseidonEncrypt.message <== [slot1,slot2,slot3];

    ecdhPoseidonEncrypt.computedCipherText <== computedCipherText;
    ecdhPoseidonEncrypt.ciphertext === computedCipherText;

}


/*
 * EnsureOnlyOneValueChanged
 *
 * Compares old and new slots to ensure exactly ONE logical value changed.
 *
 * Logical values (parameter-level comparison):
 * - 1 complete ruleset (4 rules, 96 bits) = 1 change
 * - 1 position coordinate (8 bits) = 1 change
 * - 1 metadata byte (8 bits) = 1 change
 * - 1 color nibble (4 bits) = 1 change
 */
template EnsureOnlyOneValueChanged() {
    signal input oldSlot1;
    signal input oldSlot2;
    signal input oldSlot3;
    signal input newSlot1;
    signal input newSlot2;
    signal input newSlot3;

    // Decompose slot1 to bits (old and new)
    component oldSlot1Bits = Num2Bits(254);
    component newSlot1Bits = Num2Bits(254);
    oldSlot1Bits.in <== oldSlot1;
    newSlot1Bits.in <== newSlot1;

    // Extract positions from slot1 (15 pairs starting at bit 0)
    component extractOldSlot1Positions = ExtractPositions(15);
    extractOldSlot1Positions.slotBits <== oldSlot1Bits.out;

    component extractNewSlot1Positions = ExtractPositions(15);
    extractNewSlot1Positions.slotBits <== newSlot1Bits.out;

    // Decompose slot2 to bits (old and new)
    component oldSlot2Bits = Num2Bits(254);
    component newSlot2Bits = Num2Bits(254);
    oldSlot2Bits.in <== oldSlot2;
    newSlot2Bits.in <== newSlot2;

    // Extract rulesets from old slot2 (2 rulesets starting at bit 48)
    component extractOldSlot2Rules = ExtractRulesets(48);
    extractOldSlot2Rules.bitifyedNumber <== oldSlot2Bits.out;

    // Extract rulesets from new slot2
    component extractNewSlot2Rules = ExtractRulesets(48);
    extractNewSlot2Rules.bitifyedNumber <== newSlot2Bits.out;

    // Extract positions from slot2 (3 pairs starting at bit 0)
    component extractOldSlot2Positions = ExtractPositions(3);
    extractOldSlot2Positions.slotBits <== oldSlot2Bits.out;

    component extractNewSlot2Positions = ExtractPositions(3);
    extractNewSlot2Positions.slotBits <== newSlot2Bits.out;

    // Decompose slot3 to bits (old and new)
    component oldSlot3Bits = Num2Bits(254);
    component newSlot3Bits = Num2Bits(254);
    oldSlot3Bits.in <== oldSlot3;
    newSlot3Bits.in <== newSlot3;

    // Extract positions from slot3 (2 pairs starting at bit 0)
    component extractOldSlot3Positions = ExtractPositions(2);
    extractOldSlot3Positions.slotBits <== oldSlot3Bits.out;

    component extractNewSlot3Positions = ExtractPositions(2);
    extractNewSlot3Positions.slotBits <== newSlot3Bits.out;

    // Extract rulesets from slot3 (2 rulesets starting at bit 32)
    component extractOldSlot3Rules = ExtractRulesets(32);
    extractOldSlot3Rules.bitifyedNumber <== oldSlot3Bits.out;

    component extractNewSlot3Rules = ExtractRulesets(32);
    extractNewSlot3Rules.bitifyedNumber <== newSlot3Bits.out;

    // Compare the 2 rulesets from slot2 (each ruleset = 4 rules)
    // Count each ruleset as 1 unit - if any rule in the ruleset changed, count as 1 change
    component slot2RuleComparisons[8];
    signal slot2RulesetDiffs[2]; // One per ruleset

    for (var i = 0; i < 8; i++) {
        slot2RuleComparisons[i] = IsEqual();
        slot2RuleComparisons[i].in[0] <== extractOldSlot2Rules.fullRules[i];
        slot2RuleComparisons[i].in[1] <== extractNewSlot2Rules.fullRules[i];
    }

    // Ruleset 1 (rules 0-3): check if any rule changed
    signal slot2Ruleset1Changes;
    slot2Ruleset1Changes <== (1 - slot2RuleComparisons[0].out) +
                             (1 - slot2RuleComparisons[1].out) +
                             (1 - slot2RuleComparisons[2].out) +
                             (1 - slot2RuleComparisons[3].out);

    // If any rule changed (sum > 0), count as 1 change for the entire ruleset
    component slot2Ruleset1Changed = IsZero();
    slot2Ruleset1Changed.in <== slot2Ruleset1Changes;
    slot2RulesetDiffs[0] <== 1 - slot2Ruleset1Changed.out;

    // Ruleset 2 (rules 4-7): check if any rule changed
    signal slot2Ruleset2Changes;
    slot2Ruleset2Changes <== (1 - slot2RuleComparisons[4].out) +
                             (1 - slot2RuleComparisons[5].out) +
                             (1 - slot2RuleComparisons[6].out) +
                             (1 - slot2RuleComparisons[7].out);

    component slot2Ruleset2Changed = IsZero();
    slot2Ruleset2Changed.in <== slot2Ruleset2Changes;
    slot2RulesetDiffs[1] <== 1 - slot2Ruleset2Changed.out;

    // Compare the 6 position coordinates from slot2 (3 pairs)
    component slot2PositionComparisons[6];
    signal slot2PositionDiffs[7];
    slot2PositionDiffs[0] <== 0;

    for (var i = 0; i < 6; i++) {
        slot2PositionComparisons[i] = IsEqual();
        slot2PositionComparisons[i].in[0] <== extractOldSlot2Positions.positions[i];
        slot2PositionComparisons[i].in[1] <== extractNewSlot2Positions.positions[i];
        slot2PositionDiffs[i + 1] <== slot2PositionDiffs[i] + (1 - slot2PositionComparisons[i].out);
    }

    // Compare the 30 position coordinates from slot1 (15 pairs)
    component slot1PositionComparisons[30];
    signal slot1PositionDiffs[31];
    slot1PositionDiffs[0] <== 0;

    for (var i = 0; i < 30; i++) {
        slot1PositionComparisons[i] = IsEqual();
        slot1PositionComparisons[i].in[0] <== extractOldSlot1Positions.positions[i];
        slot1PositionComparisons[i].in[1] <== extractNewSlot1Positions.positions[i];
        slot1PositionDiffs[i + 1] <== slot1PositionDiffs[i] + (1 - slot1PositionComparisons[i].out);
    }

    // Compare the 4 position coordinates from slot3 (2 pairs)
    component slot3PositionComparisons[4];
    signal slot3PositionDiffs[5];
    slot3PositionDiffs[0] <== 0;

    for (var i = 0; i < 4; i++) {
        slot3PositionComparisons[i] = IsEqual();
        slot3PositionComparisons[i].in[0] <== extractOldSlot3Positions.positions[i];
        slot3PositionComparisons[i].in[1] <== extractNewSlot3Positions.positions[i];
        slot3PositionDiffs[i + 1] <== slot3PositionDiffs[i] + (1 - slot3PositionComparisons[i].out);
    }

    // Compare the 2 rulesets from slot3 (each ruleset = 4 rules)
    // Count each ruleset as 1 unit - if any rule in the ruleset changed, count as 1 change
    component slot3RuleComparisons[8];
    signal slot3RulesetDiffs[2]; // One per ruleset

    for (var i = 0; i < 8; i++) {
        slot3RuleComparisons[i] = IsEqual();
        slot3RuleComparisons[i].in[0] <== extractOldSlot3Rules.fullRules[i];
        slot3RuleComparisons[i].in[1] <== extractNewSlot3Rules.fullRules[i];
    }

    // Ruleset 1 (rules 0-3): check if any rule changed
    signal slot3Ruleset1Changes;
    slot3Ruleset1Changes <== (1 - slot3RuleComparisons[0].out) +
                             (1 - slot3RuleComparisons[1].out) +
                             (1 - slot3RuleComparisons[2].out) +
                             (1 - slot3RuleComparisons[3].out);

    component slot3Ruleset1Changed = IsZero();
    slot3Ruleset1Changed.in <== slot3Ruleset1Changes;
    slot3RulesetDiffs[0] <== 1 - slot3Ruleset1Changed.out;

    // Ruleset 2 (rules 4-7): check if any rule changed
    signal slot3Ruleset2Changes;
    slot3Ruleset2Changes <== (1 - slot3RuleComparisons[4].out) +
                             (1 - slot3RuleComparisons[5].out) +
                             (1 - slot3RuleComparisons[6].out) +
                             (1 - slot3RuleComparisons[7].out);

    component slot3Ruleset2Changed = IsZero();
    slot3Ruleset2Changed.in <== slot3Ruleset2Changes;
    slot3RulesetDiffs[1] <== 1 - slot3Ruleset2Changed.out;

    // Extract and compare 3 metadata bytes from slot3 (bits 224-247)
    signal oldSlot3Metadata[3];
    signal newSlot3Metadata[3];

    for (var i = 0; i < 3; i++) {
        var startBit = 224 + (i * 8);

        var oldMetaValue = 0;
        var newMetaValue = 0;
        for (var b = 0; b < 8; b++) {
            oldMetaValue += oldSlot3Bits.out[startBit + b] * (1 << b);
            newMetaValue += newSlot3Bits.out[startBit + b] * (1 << b);
        }
        oldSlot3Metadata[i] <== oldMetaValue;
        newSlot3Metadata[i] <== newMetaValue;
    }

    component slot3MetadataComparisons[3];
    signal slot3MetadataDiffs[4];
    slot3MetadataDiffs[0] <== 0;

    for (var i = 0; i < 3; i++) {
        slot3MetadataComparisons[i] = IsEqual();
        slot3MetadataComparisons[i].in[0] <== oldSlot3Metadata[i];
        slot3MetadataComparisons[i].in[1] <== newSlot3Metadata[i];
        slot3MetadataDiffs[i + 1] <== slot3MetadataDiffs[i] + (1 - slot3MetadataComparisons[i].out);
    }

    // Extract and compare color from slot3 (bits 248-251)
    var oldColorValue = 0;
    var newColorValue = 0;
    for (var b = 0; b < 4; b++) {
        oldColorValue += oldSlot3Bits.out[248 + b] * (1 << b);
        newColorValue += newSlot3Bits.out[248 + b] * (1 << b);
    }

    signal oldSlot3Color;
    signal newSlot3Color;
    oldSlot3Color <== oldColorValue;
    newSlot3Color <== newColorValue;

    component slot3ColorComparison = IsEqual();
    slot3ColorComparison.in[0] <== oldSlot3Color;
    slot3ColorComparison.in[1] <== newSlot3Color;

    signal slot3ColorDiff;
    slot3ColorDiff <== 1 - slot3ColorComparison.out;

    // Sum all differences across all slots
    // Total values: 30 (slot1) + 6 (slot2 pos) + 2 (slot2 rulesets) + 4 (slot3 pos) + 2 (slot3 rulesets) + 3 (metadata) + 1 (color) = 48
    signal totalDifferences;
    totalDifferences <== slot1PositionDiffs[30] + slot2PositionDiffs[6] + slot2RulesetDiffs[0] + slot2RulesetDiffs[1] +
                         slot3PositionDiffs[4] + slot3RulesetDiffs[0] + slot3RulesetDiffs[1] + slot3MetadataDiffs[3] + slot3ColorDiff;

    // Assert either 0 or 1 value changed (allows no change or exactly one change)
    // This constraint is satisfied when totalDifferences ∈ {0, 1}
    totalDifferences * (totalDifferences - 1) === 0;
}


/*
 * AddNewDataEncryptWithOptionalCheck
 *
 * Based on EcdhPoseidonCipherTransfer but with:
 * 1. ValidateTurmitePositions check for new slots
 * 2. Optional one-value-changed check between old and new slots
 */
template AddNewDataEncryptWithOptionalCheck() {

    component verifyNewCipher = EcdhPoseidonEncrypt();
    component verifyOldCipher = EcdhPoseidonDecrypt();

    signal input myPrivateKey;
    signal input oldSenderPublicKey[2];
    signal input newReciverPublicKey[2];

    /// the shared computed key from offchain computation
    signal input newResultKey[2];
    signal input oldResultKey[2];

    // input signals for PoseidonEncryption
    signal input newMessage[3];
    signal input oldMessage[3];
    signal input newNonce;
    signal input oldNonce;
    signal input newComputedCipherText[4];
    signal input oldComputedCipherText[4];

    signal input myPublicKey[2];

    // Boolean flag: 1 = enforce one-value-changed check, 0 = skip check
    signal input enableOneValueCheck;

    // Validate that enableOneValueCheck is binary (0 or 1)
    enableOneValueCheck * (1 - enableOneValueCheck) === 0;

    // check if priv key matches pub key
    component pubKeyFromPriv = BabyPbk();
    pubKeyFromPriv.in <== myPrivateKey;

    myPublicKey[0] === pubKeyFromPriv.Ax;
    myPublicKey[1] === pubKeyFromPriv.Ay;


    //decrypt old cipher and compare message
    verifyOldCipher.myPrivateKey <== myPrivateKey;
    verifyOldCipher.senderPublicKey <== oldSenderPublicKey;
    verifyOldCipher.resultKey <== oldResultKey;
    verifyOldCipher.nonce <== oldNonce;
    verifyOldCipher.oldCipherText <== oldComputedCipherText;

    verifyOldCipher.computedMessage[0] === oldMessage[0];
    verifyOldCipher.computedMessage[1] === oldMessage[1];
    verifyOldCipher.computedMessage[2] === oldMessage[2];

    // Validate new slots are correctly formatted
    component validateSlots = ValidateTurmitePositions();
    validateSlots.slot1 <== newMessage[0];
    validateSlots.slot2 <== newMessage[1];
    validateSlots.slot3 <== newMessage[2];

    // encrypt new message and check cipher
    verifyNewCipher.myPrivateKey <== myPrivateKey;
    verifyNewCipher.reciverPublicKey <== newReciverPublicKey;
    verifyNewCipher.resultKey <== newResultKey;
    verifyNewCipher.message <== newMessage;
    verifyNewCipher.nonce <== newNonce;
    verifyNewCipher.computedCipherText <== newComputedCipherText;

    verifyNewCipher.ciphertext[0] === newComputedCipherText[0];
    verifyNewCipher.ciphertext[1] === newComputedCipherText[1];
    verifyNewCipher.ciphertext[2] === newComputedCipherText[2];
    verifyNewCipher.ciphertext[3] === newComputedCipherText[3];

    // Conditional one-value-changed check
    // If enableOneValueCheck = 1: use actual oldMessage values
    // If enableOneValueCheck = 0: use newMessage values (making old = new, so 0 differences)

    // Break down into quadratic constraints
    signal oldSlot1ToUse;
    signal oldSlot2ToUse;
    signal oldSlot3ToUse;

    signal enabledOldSlot1;
    signal enabledOldSlot2;
    signal enabledOldSlot3;
    signal disabledNewSlot1;
    signal disabledNewSlot2;
    signal disabledNewSlot3;

    // Intermediate calculations (each is quadratic)
    enabledOldSlot1 <== enableOneValueCheck * oldMessage[0];
    enabledOldSlot2 <== enableOneValueCheck * oldMessage[1];
    enabledOldSlot3 <== enableOneValueCheck * oldMessage[2];

    disabledNewSlot1 <== (1 - enableOneValueCheck) * newMessage[0];
    disabledNewSlot2 <== (1 - enableOneValueCheck) * newMessage[1];
    disabledNewSlot3 <== (1 - enableOneValueCheck) * newMessage[2];

    // Combine (addition is linear, so this is fine)
    oldSlot1ToUse <== enabledOldSlot1 + disabledNewSlot1;
    oldSlot2ToUse <== enabledOldSlot2 + disabledNewSlot2;
    oldSlot3ToUse <== enabledOldSlot3 + disabledNewSlot3;

    component ensureOneChanged = EnsureOnlyOneValueChanged();
    ensureOneChanged.oldSlot1 <== oldSlot1ToUse;
    ensureOneChanged.oldSlot2 <== oldSlot2ToUse;
    ensureOneChanged.oldSlot3 <== oldSlot3ToUse;
    ensureOneChanged.newSlot1 <== newMessage[0];
    ensureOneChanged.newSlot2 <== newMessage[1];
    ensureOneChanged.newSlot3 <== newMessage[2];
}

