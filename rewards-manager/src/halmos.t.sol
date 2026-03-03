// SPDX-License-Identifier: GPL-2.0
pragma solidity 0.8.24;

import {RewardsManager} from "./RewardsManager.sol";
import {Test} from "forge-std/Test.sol";

contract HalmosTest is Test {
    RewardsManager public rewardsManager;

    function setUp() public {
        rewardsManager = new RewardsManager();
		address vault = makeAddr("vault");
    }

    function check_VaultTimeLeftToAccrue_bounds(uint256 epochId, address vault, uint256 timePassed) public {
        vm.assume(epochId > 0 && epochId <= 5);
        vm.assume(timePassed <= 5 * rewardsManager.SECONDS_PER_EPOCH());

        vm.warp(rewardsManager.DEPLOY_TIME() + timePassed);

        uint256 timeLeft = rewardsManager.getVaultTimeLeftToAccrue(epochId, vault);

        assert(timeLeft <= rewardsManager.SECONDS_PER_EPOCH());
    }

    // doesnt work? we dont check the amount of users

    //it didnt work bc i but -= amount and thats still points + pointsb is <= totalVaultPoints
    function check_UserPoints_Sum_LessThan_VaultPoints(uint256 epochId, address vault, address userA, address userB)
        public
    {
        vm.assume(epochId > 0 && epochId <= 5);

        vm.assume(userA != userB);

        rewardsManager.accrueUser(epochId, vault, userA);
        rewardsManager.accrueUser(epochId, vault, userB);
        rewardsManager.accrueVault(epochId, vault);

        uint256 pointsA = rewardsManager.points(epochId, vault, userA);
        uint256 pointsB = rewardsManager.points(epochId, vault, userB);
        uint256 totalVaultPoints = rewardsManager.totalPoints(epochId, vault);

        assert(pointsA + pointsB <= totalVaultPoints);
    }

    // how would i check this like fuzz + FV? the days when the deposit ?
    function check_UserPoints_Sum_LessThan_VaultPoints_new(
        uint256 epochId,
        address vault,
        address userA,
        address userB,
        uint256 amountA,
        uint256 amountB
    ) public {
        vm.assume(epochId > 0 && epochId <= 5);
        vm.assume(userA != userB);

        vm.assume(userA != address(0) && userB != address(0));

        vm.assume(amountA > 0 && amountA < type(uint128).max);
        vm.assume(amountB > 0 && amountB < type(uint128).max);

        vm.warp(rewardsManager.DEPLOY_TIME() + 1 days);
        vm.prank(vault);
        rewardsManager.notifyTransfer(address(0), userA, amountA);

        vm.warp(rewardsManager.DEPLOY_TIME() + 3 days);
        vm.prank(vault);
        rewardsManager.notifyTransfer(address(0), userB, amountB);

        vm.warp(rewardsManager.DEPLOY_TIME() + rewardsManager.SECONDS_PER_EPOCH());

        rewardsManager.accrueUser(epochId, vault, userA);
        rewardsManager.accrueUser(epochId, vault, userB);
        rewardsManager.accrueVault(epochId, vault);

        uint256 pointsA = rewardsManager.points(epochId, vault, userA);
        uint256 pointsB = rewardsManager.points(epochId, vault, userB);
        uint256 totalVaultPoints = rewardsManager.totalPoints(epochId, vault);

        assert(pointsA + pointsB <= totalVaultPoints);
    }

    // tiimeout
    function check_UserPoints_Sum_LessThan_VaultPoints_new_2(
        address vault,
        address userA,
        address userB,
        uint256 amountA,
        uint256 amountB,
        uint256 timePassedA,
        uint256 timePassedB
    ) public {
        uint256 epochId = 1;
        vm.assume(userA != userB);
        vm.assume(userA != address(0) && userB != address(0));
        vm.assume(amountA > 0 && amountA < 1e50);
        vm.assume(amountB > 0 && amountB < 1e50);

        //it timed out, the more we assume the longer it loops ?
        vm.assume(timePassedA > 0 && timePassedA < timePassedB);
        vm.assume(timePassedB < rewardsManager.SECONDS_PER_EPOCH());

        uint256 baseTime = rewardsManager.DEPLOY_TIME();

        vm.warp(baseTime + timePassedA);
        vm.prank(vault);
        rewardsManager.notifyTransfer(address(0), userA, amountA);

        vm.warp(baseTime + timePassedB);
        vm.prank(vault);
        rewardsManager.notifyTransfer(address(0), userB, amountB);

        vm.warp(baseTime + rewardsManager.SECONDS_PER_EPOCH());

        rewardsManager.accrueUser(epochId, vault, userA);
        rewardsManager.accrueUser(epochId, vault, userB);
        rewardsManager.accrueVault(epochId, vault);

        uint256 pointsA = rewardsManager.points(epochId, vault, userA);
        uint256 pointsB = rewardsManager.points(epochId, vault, userB);
        uint256 totalVaultPoints = rewardsManager.totalPoints(epochId, vault);

        assert(pointsA + pointsB <= totalVaultPoints);
    }

	// timeout bc we had amountA and amountB and a check to check they are equal
	// amount as par didnt work as well 
    function check_UserA_has_more_points_then_user_b(
        address vault,
        address userA,
        address userB,
        uint256 timePassedA,
        uint256 timePassedB
    ) public {
		uint256 epochId = 1;
		vm.assume(userA != userB);
        vm.assume(userA != address(0) && userB != address(0));
        
        uint256 amount = 1e18; // 1 whole token

        vm.assume(timePassedA > 0 && timePassedA < timePassedB);
        vm.assume(timePassedB < rewardsManager.SECONDS_PER_EPOCH());

        uint256 baseTime = rewardsManager.DEPLOY_TIME();

        vm.warp(baseTime + timePassedA);
        vm.prank(vault);
        rewardsManager.notifyTransfer(address(0), userA, amount);

        vm.warp(baseTime + timePassedB);
        vm.prank(vault);
        rewardsManager.notifyTransfer(address(0), userB, amount);

        vm.warp(baseTime + rewardsManager.SECONDS_PER_EPOCH());

        rewardsManager.accrueUser(epochId, vault, userA);
        rewardsManager.accrueUser(epochId, vault, userB);
        rewardsManager.accrueVault(epochId, vault);

        uint256 pointsA = rewardsManager.points(epochId, vault, userA);
        uint256 pointsB = rewardsManager.points(epochId, vault, userB);

        assert(pointsA > pointsB);
	}
}
