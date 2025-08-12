// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/Game.sol"; 

// --- Part 1: Unit Tests ---
//Note* I tested using Foundry rather than Medusa 
// this require statement breaks the contract require(msg.sender == currentKing, "Game: You are already the king. No need to re-claim."); on one after the first king can claim


contract GameUnitTest is Test {
    Game public game;
    address public owner = address(0x1);
    address[] public players;

    uint256 constant INITIAL_FEE = 0.1 ether;

    function setUp() public {
        // Deploy the contract as the owner
        vm.prank(owner);
        game = new Game(INITIAL_FEE, 1 hours, 10, 5);

        // Create and fund 10 players for our tests
        for (uint i = 1; i <= 10; i++) {
            address newPlayer = address(uint160(i + 100));
            players.push(newPlayer);
            vm.deal(newPlayer, 100 ether);
        }
    }


    function test_PlayerCanClaimEmptyThrone() public {
        vm.prank(players[0]);
        game.claimThrone{value: INITIAL_FEE}();
        assertEq(game.currentKing(), players[0]);
    }

  
    function test_PlayerCanDethroneKing() public {
        

        // Player 0 claims first
        vm.prank(players[0]);
        game.claimThrone{value: INITIAL_FEE}();

        // Player 1 dethrones Player 0
        uint256 nextClaimFee = game.claimFee();
        vm.prank(players[1]);
        game.claimThrone{value: nextClaimFee}();

        assertEq(game.currentKing(), players[1]);
    }

    function test_TenPlayerGame() public {
       

        for (uint i = 0; i < players.length; i++) {
            address currentPlayer = players[i];
            uint256 currentClaimFee = game.claimFee();
            vm.prank(currentPlayer);
            game.claimThrone{value: currentClaimFee}();
        }

        assertEq(game.currentKing(), players[9]);
        assertEq(game.totalClaims(), 10);
    }
}



contract GameInvariantTest is Test {
    Game public game;
    // an array of addresses for the fuzzer to use as callers.
    address[] public users;

    constructor() {
        // Create 5 user addresses for the fuzzer to pick from.
        users.push(address(0x100));
        users.push(address(0x200));
        users.push(address(0x300));
        users.push(address(0x400));
        users.push(address(0x500));
    }

    function setUp() public {
        // Deploy a fresh contract for each fuzz run.
        game = new Game(0.1 ether, 1 hours, 10, 5);
        // Give the fuzzer's users some ETH to play with.
        for(uint i = 0; i < users.length; i++) {
            vm.deal(users[i], 100 ether);
        }
    }

  
    // This function MUST hold true after every single transaction in a fuzz run.
    function invariant_EthConservation() public view {
        // The contract's ETH balance must always equal the sum of its internal accounting.
        // =
        assertEq(address(game).balance, game.pot() + game.platformFeesBalance());
    }

    // --- Fuzzer Actions ---
    
    function claimThrone(address sender, uint128 value) public {
        
        uint256 amountToSend = bound(value, 0, 10 ether);
        vm.prank(sender);
       
        try game.claimThrone{value: amountToSend}() {} catch {}
    }

    function declareWinner(address sender) public {
        vm.prank(sender);
        try game.declareWinner() {} catch {}
    }
}