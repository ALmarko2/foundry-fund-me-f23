//SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {Test, console} from "forge-std/Test.sol";
import {FundMe} from "../../src/FundMe.sol";
import {DeployFundMe} from "../../script/DeployFundMe.s.sol";

contract FundMeTest is Test {

    FundMe fundMe;
    address USER = makeAddr("user");
    uint256 constant SEND_VALUE = 0.1 ether;
    uint256 constant STARTING_BALANCE = 10 ether;
    uint256 constant GAS_PRICE = 1;

    function setUp() public {
        DeployFundMe deployFundMe = new DeployFundMe();
        fundMe = deployFundMe.run();        
        vm.deal(USER, STARTING_BALANCE); // Give USER some ether

    }

    function testMinimumUsd() public view {
        assertEq(fundMe.MINIMUM_USD(), 5 * 10 ** 18);
    }

    function testFundFailesWithoutEnoughEth() public {
        vm.expectRevert();
        fundMe.fund(); // 0 ether is less than 5 USD at current rates
    }   

    modifier funded() {
        vm.prank(USER);
        fundMe.fund{value: SEND_VALUE}(); // USER funds with 0.1 ether
        _;
    }   

    function testFundUpdatesFundedDataStructure() public funded {
        uint256 amountFunded = fundMe.getAddressToAmountFunded(USER);
        assertEq(amountFunded, SEND_VALUE); // 5 ETH in wei
    }

    function testAddsFunderToArrayOfFunders() public funded {
        address funder = fundMe.getFunder(0);
        assertEq(funder, USER); // The first funder should be USER
    }

    function testOnlyOwnerCanWithdraw() public funded {
        vm.expectRevert("FundMe__NotOwner()");
        vm.prank(USER);
        fundMe.withdraw(); // USER tries to withdraw
    }

    function testWithdrawWithSingleFunder() public funded {
        uint256 startingOwnerBalance = fundMe.getOwner().balance;
        uint256 startingFundMeBalance = address(fundMe).balance;

        vm.prank(fundMe.getOwner());
        fundMe.withdraw(); // Owner withdraws

        uint256 endingOwnerBalance = fundMe.getOwner().balance;
        uint256 endingFundMeBalance = address(fundMe).balance;
        assertEq(endingFundMeBalance, 0); // FundMe balance should be 0
        assertEq(endingOwnerBalance, startingOwnerBalance + startingFundMeBalance);
    }

    function testWithdrawFromMultipleFunders() public funded {
        uint160 numberOfFunders = 10;
        uint160 startingFunderIndex = 1;
        for (uint160 i = startingFunderIndex; i < numberOfFunders; i++) {
            hoax(address(i), SEND_VALUE); // Create a new funder with SEND_VALUE
            fundMe.fund{value: SEND_VALUE}(); // Each funder funds the contract
        }

        uint256 startingOwnerBalance = fundMe.getOwner().balance;
        uint256 startingFundMeBalance = address(fundMe).balance;

        vm.startPrank(fundMe.getOwner());
        fundMe.withdraw(); // Owner withdraws
        vm.stopPrank();

        assert(address(fundMe).balance == 0); // FundMe balance should be 0
        assert(startingFundMeBalance + startingOwnerBalance == fundMe.getOwner().balance);
    }   

    function testWithdrawFromMultipleFundersCheaper() public funded {
        uint160 numberOfFunders = 10;
        uint160 startingFunderIndex = 1;
        for (uint160 i = startingFunderIndex; i < numberOfFunders; i++) {
            hoax(address(i), SEND_VALUE); // Create a new funder with SEND_VALUE
            fundMe.fund{value: SEND_VALUE}(); // Each funder funds the contract
        }

        uint256 startingOwnerBalance = fundMe.getOwner().balance;
        uint256 startingFundMeBalance = address(fundMe).balance;

        vm.startPrank(fundMe.getOwner());
        fundMe.cheaperWithdraw(); // Owner withdraws
        vm.stopPrank();

        assert(address(fundMe).balance == 0); // FundMe balance should be 0
        assert(startingFundMeBalance + startingOwnerBalance == fundMe.getOwner().balance);
    }   
}