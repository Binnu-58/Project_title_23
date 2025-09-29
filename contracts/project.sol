// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

contract Project {
    struct Campaign {
        address payable creator;
        string title;
        string description;
        uint256 goalAmount;
        uint256 deadline;
        uint256 amountRaised;
        bool completed;
        bool fundsWithdrawn;
    }

    mapping(uint256 => Campaign) public campaigns;
    mapping(uint256 => mapping(address => uint256)) public contributions;
    uint256 public campaignCount;

    event CampaignCreated(
        uint256 indexed campaignId,
        address indexed creator,
        string title,
        uint256 goalAmount,
        uint256 deadline
    );

    event ContributionMade(
        uint256 indexed campaignId,
        address indexed contributor,
        uint256 amount
    );

    event FundsWithdrawn(
        uint256 indexed campaignId,
        address indexed creator,
        uint256 amount
    );

    event RefundClaimed(
        uint256 indexed campaignId,
        address indexed contributor,
        uint256 amount
    );

    // Core Function 1: Create a new crowdfunding campaign
    function createCampaign(
        string memory _title,
        string memory _description,
        uint256 _goalAmount,
        uint256 _durationInDays
    ) public {
        require(_goalAmount > 0, "Goal amount must be greater than 0");
        require(_durationInDays > 0, "Duration must be greater than 0");

        uint256 deadline = block.timestamp + (_durationInDays * 1 days);

        campaigns[campaignCount] = Campaign({
            creator: payable(msg.sender),
            title: _title,
            description: _description,
            goalAmount: _goalAmount,
            deadline: deadline,
            amountRaised: 0,
            completed: false,
            fundsWithdrawn: false
        });

        emit CampaignCreated(
            campaignCount,
            msg.sender,
            _title,
            _goalAmount,
            deadline
        );

        campaignCount++;
    }

    // Core Function 2: Contribute to a campaign
    function contribute(uint256 _campaignId) public payable {
        Campaign storage campaign = campaigns[_campaignId];

        require(_campaignId < campaignCount, "Campaign does not exist");
        require(block.timestamp < campaign.deadline, "Campaign has ended");
        require(msg.value > 0, "Contribution must be greater than 0");
        require(!campaign.completed, "Campaign already completed");

        contributions[_campaignId][msg.sender] += msg.value;
        campaign.amountRaised += msg.value;

        emit ContributionMade(_campaignId, msg.sender, msg.value);

        // Mark campaign as completed if goal is reached
        if (campaign.amountRaised >= campaign.goalAmount) {
            campaign.completed = true;
        }
    }

    // Core Function 3: Withdraw funds (if goal reached) or claim refund (if goal not reached)
    function withdrawOrRefund(uint256 _campaignId) public {
        Campaign storage campaign = campaigns[_campaignId];

        require(_campaignId < campaignCount, "Campaign does not exist");
        require(block.timestamp >= campaign.deadline, "Campaign still active");

        // If goal was reached, allow creator to withdraw
        if (campaign.amountRaised >= campaign.goalAmount) {
            require(msg.sender == campaign.creator, "Only creator can withdraw");
            require(!campaign.fundsWithdrawn, "Funds already withdrawn");

            uint256 amount = campaign.amountRaised;
            campaign.fundsWithdrawn = true;

            campaign.creator.transfer(amount);

            emit FundsWithdrawn(_campaignId, msg.sender, amount);
        } else {
            // If goal was not reached, allow contributors to claim refund
            uint256 contributedAmount = contributions[_campaignId][msg.sender];
            require(contributedAmount > 0, "No contributions to refund");

            contributions[_campaignId][msg.sender] = 0;

            payable(msg.sender).transfer(contributedAmount);

            emit RefundClaimed(_campaignId, msg.sender, contributedAmount);
        }
    }

    // Helper function to get campaign details
    function getCampaign(uint256 _campaignId)
        public
        view
        returns (
            address creator,
            string memory title,
            string memory description,
            uint256 goalAmount,
            uint256 deadline,
            uint256 amountRaised,
            bool completed,
            bool fundsWithdrawn
        )
    {
        require(_campaignId < campaignCount, "Campaign does not exist");
        Campaign memory campaign = campaigns[_campaignId];

        return (
            campaign.creator,
            campaign.title,
            campaign.description,
            campaign.goalAmount,
            campaign.deadline,
            campaign.amountRaised,
            campaign.completed,
            campaign.fundsWithdrawn
        );
    }

    // Helper function to get user's contribution to a campaign
    function getContribution(uint256 _campaignId, address _contributor)
        public
        view
        returns (uint256)
    {
        return contributions[_campaignId][_contributor];
    }
}
