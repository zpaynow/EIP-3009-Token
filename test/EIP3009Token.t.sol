// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {EIP3009Token} from "../src/EIP3009Token.sol";

contract EIP3009TokenTest is Test {
    EIP3009Token public token;

    address public owner;
    address public alice;
    address public bob;
    address public charlie;

    uint256 public ownerPrivateKey;
    uint256 public alicePrivateKey;
    uint256 public bobPrivateKey;

    string constant TOKEN_NAME = "Test Token";
    string constant TOKEN_VERSION = "1";
    string constant TOKEN_SYMBOL = "TEST";
    uint8 constant TOKEN_DECIMALS = 18;
    uint256 constant INITIAL_SUPPLY = 1000000 * 10 ** TOKEN_DECIMALS;

    function setUp() public {
        ownerPrivateKey = 0xA11CE;
        alicePrivateKey = 0xB0B;
        bobPrivateKey = 0xC0C;

        owner = vm.addr(ownerPrivateKey);
        alice = vm.addr(alicePrivateKey);
        bob = vm.addr(bobPrivateKey);
        charlie = makeAddr("charlie");

        // Set timestamp to a reasonable value to avoid underflow in tests
        vm.warp(1000000);

        vm.prank(owner);
        token = new EIP3009Token(
            TOKEN_NAME,
            TOKEN_VERSION,
            TOKEN_SYMBOL,
            TOKEN_DECIMALS,
            INITIAL_SUPPLY
        );
    }

    // ============ Basic ERC20 Tests ============

    function test_Metadata() public view {
        assertEq(token.name(), TOKEN_NAME);
        assertEq(token.version(), TOKEN_VERSION);
        assertEq(token.symbol(), TOKEN_SYMBOL);
        assertEq(token.decimals(), TOKEN_DECIMALS);
        assertEq(token.totalSupply(), INITIAL_SUPPLY);
    }

    function test_InitialBalance() public view {
        assertEq(token.balanceOf(owner), INITIAL_SUPPLY);
        assertEq(token.balanceOf(alice), 0);
    }

    function test_Transfer() public {
        uint256 amount = 1000 * 10 ** TOKEN_DECIMALS;

        vm.prank(owner);
        bool success = token.transfer(alice, amount);

        assertTrue(success);
        assertEq(token.balanceOf(owner), INITIAL_SUPPLY - amount);
        assertEq(token.balanceOf(alice), amount);
    }

    function test_TransferFailsInsufficientBalance() public {
        uint256 amount = 1000 * 10 ** TOKEN_DECIMALS;

        vm.prank(alice);
        vm.expectRevert("ERC20: transfer amount exceeds balance");
        token.transfer(bob, amount);
    }

    function test_Approve() public {
        uint256 amount = 1000 * 10 ** TOKEN_DECIMALS;

        vm.prank(owner);
        bool success = token.approve(alice, amount);

        assertTrue(success);
        assertEq(token.allowance(owner, alice), amount);
    }

    function test_TransferFrom() public {
        uint256 amount = 1000 * 10 ** TOKEN_DECIMALS;

        vm.prank(owner);
        token.approve(alice, amount);

        vm.prank(alice);
        bool success = token.transferFrom(owner, bob, amount);

        assertTrue(success);
        assertEq(token.balanceOf(owner), INITIAL_SUPPLY - amount);
        assertEq(token.balanceOf(bob), amount);
        assertEq(token.allowance(owner, alice), 0);
    }

    function test_IncreaseAllowance() public {
        uint256 initialAmount = 1000 * 10 ** TOKEN_DECIMALS;
        uint256 increaseAmount = 500 * 10 ** TOKEN_DECIMALS;

        vm.startPrank(owner);
        token.approve(alice, initialAmount);
        token.increaseAllowance(alice, increaseAmount);
        vm.stopPrank();

        assertEq(token.allowance(owner, alice), initialAmount + increaseAmount);
    }

    function test_DecreaseAllowance() public {
        uint256 initialAmount = 1000 * 10 ** TOKEN_DECIMALS;
        uint256 decreaseAmount = 300 * 10 ** TOKEN_DECIMALS;

        vm.startPrank(owner);
        token.approve(alice, initialAmount);
        token.decreaseAllowance(alice, decreaseAmount);
        vm.stopPrank();

        assertEq(token.allowance(owner, alice), initialAmount - decreaseAmount);
    }

    // ============ EIP-2612 Permit Tests ============

    function test_Permit() public {
        uint256 amount = 1000 * 10 ** TOKEN_DECIMALS;
        uint256 deadline = block.timestamp + 1 hours;
        uint256 nonce = token.nonces(owner);

        bytes32 domainSeparator = token.DOMAIN_SEPARATOR();
        bytes32 permitTypehash = token.PERMIT_TYPEHASH();

        bytes32 structHash = keccak256(
            abi.encode(permitTypehash, owner, alice, amount, nonce, deadline)
        );

        bytes32 digest = keccak256(
            abi.encodePacked("\x19\x01", domainSeparator, structHash)
        );

        (uint8 v, bytes32 r, bytes32 s) = vm.sign(ownerPrivateKey, digest);

        token.permit(owner, alice, amount, deadline, v, r, s);

        assertEq(token.allowance(owner, alice), amount);
        assertEq(token.nonces(owner), nonce + 1);
    }

    function test_PermitExpired() public {
        uint256 amount = 1000 * 10 ** TOKEN_DECIMALS;
        uint256 deadline = block.timestamp - 1;
        uint256 nonce = token.nonces(owner);

        bytes32 domainSeparator = token.DOMAIN_SEPARATOR();
        bytes32 permitTypehash = token.PERMIT_TYPEHASH();

        bytes32 structHash = keccak256(
            abi.encode(permitTypehash, owner, alice, amount, nonce, deadline)
        );

        bytes32 digest = keccak256(
            abi.encodePacked("\x19\x01", domainSeparator, structHash)
        );

        (uint8 v, bytes32 r, bytes32 s) = vm.sign(ownerPrivateKey, digest);

        vm.expectRevert("EIP2612: permit is expired");
        token.permit(owner, alice, amount, deadline, v, r, s);
    }

    function test_PermitInvalidSignature() public {
        uint256 amount = 1000 * 10 ** TOKEN_DECIMALS;
        uint256 deadline = block.timestamp + 1 hours;
        uint256 nonce = token.nonces(owner);

        bytes32 domainSeparator = token.DOMAIN_SEPARATOR();
        bytes32 permitTypehash = token.PERMIT_TYPEHASH();

        bytes32 structHash = keccak256(
            abi.encode(permitTypehash, owner, alice, amount, nonce, deadline)
        );

        bytes32 digest = keccak256(
            abi.encodePacked("\x19\x01", domainSeparator, structHash)
        );

        // Sign with wrong private key
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(alicePrivateKey, digest);

        vm.expectRevert("EIP2612: invalid signature");
        token.permit(owner, alice, amount, deadline, v, r, s);
    }

    // ============ EIP-3009 Transfer With Authorization Tests ============

    function test_TransferWithAuthorization() public {
        // Setup: Give owner some tokens and alice will execute the transfer
        uint256 amount = 1000 * 10 ** TOKEN_DECIMALS;
        uint256 validAfter = block.timestamp - 100;
        uint256 validBefore = block.timestamp + 1 hours;
        bytes32 nonce = keccak256(abi.encodePacked(owner, alice, amount));

        bytes32 domainSeparator = token.DOMAIN_SEPARATOR();
        bytes32 typeHash = token.TRANSFER_WITH_AUTHORIZATION_TYPEHASH();

        bytes32 structHash = keccak256(
            abi.encode(
                typeHash,
                owner,
                bob,
                amount,
                validAfter,
                validBefore,
                nonce
            )
        );

        bytes32 digest = keccak256(
            abi.encodePacked("\x19\x01", domainSeparator, structHash)
        );

        (uint8 v, bytes32 r, bytes32 s) = vm.sign(ownerPrivateKey, digest);

        // Alice executes the transfer on behalf of owner
        vm.prank(alice);
        token.transferWithAuthorization(
            owner,
            bob,
            amount,
            validAfter,
            validBefore,
            nonce,
            v,
            r,
            s
        );

        assertEq(token.balanceOf(owner), INITIAL_SUPPLY - amount);
        assertEq(token.balanceOf(bob), amount);
        assertTrue(token.authorizationState(owner, nonce));
    }

    function test_TransferWithAuthorizationNotYetValid() public {
        uint256 amount = 1000 * 10 ** TOKEN_DECIMALS;
        uint256 validAfter = block.timestamp + 1 hours;
        uint256 validBefore = block.timestamp + 2 hours;
        bytes32 nonce = keccak256(abi.encodePacked(owner, alice, amount));

        bytes32 domainSeparator = token.DOMAIN_SEPARATOR();
        bytes32 typeHash = token.TRANSFER_WITH_AUTHORIZATION_TYPEHASH();

        bytes32 structHash = keccak256(
            abi.encode(
                typeHash,
                owner,
                bob,
                amount,
                validAfter,
                validBefore,
                nonce
            )
        );

        bytes32 digest = keccak256(
            abi.encodePacked("\x19\x01", domainSeparator, structHash)
        );

        (uint8 v, bytes32 r, bytes32 s) = vm.sign(ownerPrivateKey, digest);

        vm.prank(alice);
        vm.expectRevert("EIP3009: authorization is not yet valid");
        token.transferWithAuthorization(
            owner,
            bob,
            amount,
            validAfter,
            validBefore,
            nonce,
            v,
            r,
            s
        );
    }

    function test_TransferWithAuthorizationExpired() public {
        uint256 amount = 1000 * 10 ** TOKEN_DECIMALS;
        uint256 validAfter = block.timestamp - 2 hours;
        uint256 validBefore = block.timestamp - 1 hours;
        bytes32 nonce = keccak256(abi.encodePacked(owner, alice, amount));

        bytes32 domainSeparator = token.DOMAIN_SEPARATOR();
        bytes32 typeHash = token.TRANSFER_WITH_AUTHORIZATION_TYPEHASH();

        bytes32 structHash = keccak256(
            abi.encode(
                typeHash,
                owner,
                bob,
                amount,
                validAfter,
                validBefore,
                nonce
            )
        );

        bytes32 digest = keccak256(
            abi.encodePacked("\x19\x01", domainSeparator, structHash)
        );

        (uint8 v, bytes32 r, bytes32 s) = vm.sign(ownerPrivateKey, digest);

        vm.prank(alice);
        vm.expectRevert("EIP3009: authorization is expired");
        token.transferWithAuthorization(
            owner,
            bob,
            amount,
            validAfter,
            validBefore,
            nonce,
            v,
            r,
            s
        );
    }

    function test_TransferWithAuthorizationReplayProtection() public {
        uint256 amount = 1000 * 10 ** TOKEN_DECIMALS;
        uint256 validAfter = block.timestamp - 100;
        uint256 validBefore = block.timestamp + 1 hours;
        bytes32 nonce = keccak256(abi.encodePacked(owner, alice, amount));

        bytes32 domainSeparator = token.DOMAIN_SEPARATOR();
        bytes32 typeHash = token.TRANSFER_WITH_AUTHORIZATION_TYPEHASH();

        bytes32 structHash = keccak256(
            abi.encode(
                typeHash,
                owner,
                bob,
                amount,
                validAfter,
                validBefore,
                nonce
            )
        );

        bytes32 digest = keccak256(
            abi.encodePacked("\x19\x01", domainSeparator, structHash)
        );

        (uint8 v, bytes32 r, bytes32 s) = vm.sign(ownerPrivateKey, digest);

        // First transfer should succeed
        vm.prank(alice);
        token.transferWithAuthorization(
            owner,
            bob,
            amount,
            validAfter,
            validBefore,
            nonce,
            v,
            r,
            s
        );

        // Second transfer with same nonce should fail
        vm.prank(alice);
        vm.expectRevert("EIP3009: authorization is used");
        token.transferWithAuthorization(
            owner,
            bob,
            amount,
            validAfter,
            validBefore,
            nonce,
            v,
            r,
            s
        );
    }

    // ============ EIP-3009 Receive With Authorization Tests ============

    function test_ReceiveWithAuthorization() public {
        uint256 amount = 1000 * 10 ** TOKEN_DECIMALS;
        uint256 validAfter = block.timestamp - 100;
        uint256 validBefore = block.timestamp + 1 hours;
        bytes32 nonce = keccak256(abi.encodePacked(owner, bob, amount));

        bytes32 domainSeparator = token.DOMAIN_SEPARATOR();
        bytes32 typeHash = token.RECEIVE_WITH_AUTHORIZATION_TYPEHASH();

        bytes32 structHash = keccak256(
            abi.encode(
                typeHash,
                owner,
                bob,
                amount,
                validAfter,
                validBefore,
                nonce
            )
        );

        bytes32 digest = keccak256(
            abi.encodePacked("\x19\x01", domainSeparator, structHash)
        );

        (uint8 v, bytes32 r, bytes32 s) = vm.sign(ownerPrivateKey, digest);

        // Bob receives the transfer
        vm.prank(bob);
        token.receiveWithAuthorization(
            owner,
            bob,
            amount,
            validAfter,
            validBefore,
            nonce,
            v,
            r,
            s
        );

        assertEq(token.balanceOf(owner), INITIAL_SUPPLY - amount);
        assertEq(token.balanceOf(bob), amount);
        assertTrue(token.authorizationState(owner, nonce));
    }

    function test_ReceiveWithAuthorizationCallerMustBePayee() public {
        uint256 amount = 1000 * 10 ** TOKEN_DECIMALS;
        uint256 validAfter = block.timestamp - 100;
        uint256 validBefore = block.timestamp + 1 hours;
        bytes32 nonce = keccak256(abi.encodePacked(owner, bob, amount));

        bytes32 domainSeparator = token.DOMAIN_SEPARATOR();
        bytes32 typeHash = token.RECEIVE_WITH_AUTHORIZATION_TYPEHASH();

        bytes32 structHash = keccak256(
            abi.encode(
                typeHash,
                owner,
                bob,
                amount,
                validAfter,
                validBefore,
                nonce
            )
        );

        bytes32 digest = keccak256(
            abi.encodePacked("\x19\x01", domainSeparator, structHash)
        );

        (uint8 v, bytes32 r, bytes32 s) = vm.sign(ownerPrivateKey, digest);

        // Alice tries to execute but should fail since she's not the payee
        vm.prank(alice);
        vm.expectRevert("EIP3009: caller must be the payee");
        token.receiveWithAuthorization(
            owner,
            bob,
            amount,
            validAfter,
            validBefore,
            nonce,
            v,
            r,
            s
        );
    }

    // ============ EIP-3009 Cancel Authorization Tests ============

    function test_CancelAuthorization() public {
        bytes32 nonce = keccak256(abi.encodePacked("cancel", owner));

        bytes32 domainSeparator = token.DOMAIN_SEPARATOR();
        bytes32 typeHash = token.CANCEL_AUTHORIZATION_TYPEHASH();

        bytes32 structHash = keccak256(
            abi.encode(typeHash, owner, nonce)
        );

        bytes32 digest = keccak256(
            abi.encodePacked("\x19\x01", domainSeparator, structHash)
        );

        (uint8 v, bytes32 r, bytes32 s) = vm.sign(ownerPrivateKey, digest);

        assertFalse(token.authorizationState(owner, nonce));

        // Anyone can cancel with valid signature
        vm.prank(alice);
        token.cancelAuthorization(owner, nonce, v, r, s);

        assertTrue(token.authorizationState(owner, nonce));
    }

    function test_CancelAuthorizationAlreadyUsed() public {
        bytes32 nonce = keccak256(abi.encodePacked("cancel", owner));

        bytes32 domainSeparator = token.DOMAIN_SEPARATOR();
        bytes32 typeHash = token.CANCEL_AUTHORIZATION_TYPEHASH();

        bytes32 structHash = keccak256(
            abi.encode(typeHash, owner, nonce)
        );

        bytes32 digest = keccak256(
            abi.encodePacked("\x19\x01", domainSeparator, structHash)
        );

        (uint8 v, bytes32 r, bytes32 s) = vm.sign(ownerPrivateKey, digest);

        // First cancellation should succeed
        vm.prank(alice);
        token.cancelAuthorization(owner, nonce, v, r, s);

        // Second cancellation should fail
        vm.prank(alice);
        vm.expectRevert("EIP3009: authorization is used");
        token.cancelAuthorization(owner, nonce, v, r, s);
    }

    function test_CancelAuthorizationInvalidSignature() public {
        bytes32 nonce = keccak256(abi.encodePacked("cancel", owner));

        bytes32 domainSeparator = token.DOMAIN_SEPARATOR();
        bytes32 typeHash = token.CANCEL_AUTHORIZATION_TYPEHASH();

        bytes32 structHash = keccak256(
            abi.encode(typeHash, owner, nonce)
        );

        bytes32 digest = keccak256(
            abi.encodePacked("\x19\x01", domainSeparator, structHash)
        );

        // Sign with wrong private key
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(alicePrivateKey, digest);

        vm.prank(alice);
        vm.expectRevert("EIP3009: invalid signature");
        token.cancelAuthorization(owner, nonce, v, r, s);
    }

    // ============ Fuzz Tests ============

    function testFuzz_Transfer(address to, uint256 amount) public {
        vm.assume(to != address(0));
        vm.assume(to != owner); // Avoid transferring to self
        vm.assume(amount > 0 && amount <= INITIAL_SUPPLY);

        vm.prank(owner);
        token.transfer(to, amount);

        assertEq(token.balanceOf(to), amount);
        assertEq(token.balanceOf(owner), INITIAL_SUPPLY - amount);
    }

    function testFuzz_Approve(address spender, uint256 amount) public {
        vm.assume(spender != address(0));

        vm.prank(owner);
        token.approve(spender, amount);

        assertEq(token.allowance(owner, spender), amount);
    }
}
