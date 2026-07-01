N = 10^4; 
AVERAGE_DEGREE = 10;
EDGE_PROB = AVERAGE_DEGREE / (N-1); 

%Generate Erdos-Renyi Random Network

A = sparse(N, N);
for i = 1:N
    for j = (i+1):N
        U = rand;
        if U < EDGE_PROB
            A(i, j) = 1; 
            A(j, i) = 1; 
        end
    end
end

% Check if fully connected
G = graph(A);
bins = conncomp(G);
isConnected = (max(bins) == 1)



% Create vector containing a list of each node's neighbors
neighbors = cell(N,1);
for i = 1:N
    neighbors{i} = find(A(i, :)); %find non-zero indices for each row
end


% Initialize Constants
PRINCIPAL = 500;
POTENTIAL = 0;
INVESTOR  = 1;
DIVESTOR  = 2;


%Set up State vector
states = zeros(N,1);
originator = randi(N); %use randi(N,10,1) to start with more schemers
states(originator) = INVESTOR; 



% Track each persons deposits 
deposits = zeros(N,1);
deposits(originator) = PRINCIPAL;

% Bank to track when Ponzi scheme runs out of money
bank = sum(deposits);

% Track users withdrawals - 
withdrawals = zeros(N,1);

% Track users earnings and time inside scheme
earnings = zeros(N,1);
timeIn = zeros(N,1);


% Densities
pDensity = [];
iDensity = [];
dDensity = [];

% Simulation parameters

interestRate = 0.05;
interestPeriod = 30;

withdrawalRate = 0.01;
spreadingRate = 0.005; %THRESHOLD: withdrawalRate/AVERAGE_DEGREE

time = 1; 
frequency = 1; %days

% Useful info
bankHistory = zeros(500,1);
bankHistory(1) = bank;

% Fund info
fundIn = zeros(500,1);
fundIn(1) = sum(deposits);
fundOut = zeros(500,1);
fundFlux = zeros(500,1);
fundFlux(1) = fundIn(1) - fundOut(1);
quit = 0;

while quit == 0 % i.e. while there's money to pay out investors...
    time = time + frequency;

    % update list of investor indices
    investors = find(states == INVESTOR);

    %update densities
    
    pDensity = [pDensity; sum(states == POTENTIAL) / N];
    iDensity = [iDensity; sum(states == INVESTOR) / N];
    dDensity = [dDensity; sum(states == DIVESTOR) / N];

    
    %Check interest period
    if mod(time,interestPeriod) == 0
        % Calculate interest earned for each investor
        interestEarnedInPeriod = deposits(investors) * interestRate;

        % Sum all interest earned
        totalInterestInPeriod = sum(interestEarnedInPeriod);

        % Make sure bank can pay
        if bank >= totalInterestInPeriod

            % Pay out investors since bank can pay
            earnings(investors) = earnings(investors) + interestEarnedInPeriod;

            % Take from bank
            bank = bank - totalInterestInPeriod;

            %Update fundOut
            fundOut(time) = fundOut(time) + totalInterestInPeriod;

        else
            quit = 1;
            disp('No more money for interest payment')
            break;
        end
    end



    % Withdrawals
    for node = investors'
        % Generate U(0,1)
        U = rand;

        % If not the originator and U is below the withdrawal rate, divest
        if node ~= originator && U < withdrawalRate 
            states(node) = DIVESTOR;

            % do the withdrawal if bank has enough cash
            if bank >= deposits(node)

                % update withdrawals
                withdrawals(node) = deposits(node);

                % take from bank
                bank = bank - deposits(node);

                % update fundOut
                fundOut(time) = fundOut(time) + withdrawals(node);
            else 
                quit = 1;
                disp('No more money for withdrawal')
                break;

            end
        end
    end



    %Recruitment
    if quit == 0
        for node = investors'
            % Get neighbors of the node
            neighborsOfNode = neighbors{node};

            % For each neighbor of the node, try to recruit
            for friend = neighborsOfNode
                U = rand; % U(0,1)

                % If their neighbor can be converted & U is below spreading Prob, convert
                if states(friend) == POTENTIAL && U <= spreadingRate

                    % Update states
                    states(friend) = INVESTOR;

                    % Update deposits
                    deposits(friend) = PRINCIPAL;

                    % Deposit money
                    bank = bank + PRINCIPAL;

                    % Update fundIn
                    fundIn(time) = fundIn(time) + PRINCIPAL;
                end

            end
        end
    end

    bankHistory(time) = bank;
    fundFlux(time) = fundIn(time) - fundOut(time);
       
end

% The order in the simulation prevents investors from becoming divestors in
% the same time step



time
t = 1:length(iDensity);

figure;
plot(t,pDensity,'LineWidth',2)
hold on
plot(t,iDensity,'LineWidth',2)
plot(t,dDensity,'LineWidth',2)
xlabel('Time')
ylabel('Density')
title('Densities')
legend('Potential','Investor','Divestor','Location','best')
set(gca,'FontSize',16,'FontName','Helvetica');
ylim([0 1])
grid on
box on

figure;
plot(bankHistory(1:time),'LineWidth',2)
xlabel('Time')
ylabel('Bank Balance')
title('Bank Balance')
set(gca,'FontSize',16,'FontName','Helvetica');
grid on
box on

figure;
plot(fundFlux(1:time),'LineWidth',2)
hold on
yline(0,'--')
xlabel('Time')
ylabel('Fund Flux')
title('Daily Fund Flux')
set(gca,'FontSize',16,'FontName','Helvetica');
grid on
box on


figure;

bar(1:time, fundIn(1:time), 'FaceColor',[0.2 0.7 0.2]);
hold on
bar(1:time, -fundOut(1:time), 'FaceColor',[0.8 0.2 0.2]);

yline(0,'k','LineWidth',1.5)

xlabel('Time (days)')
ylabel('Fund Flow')
title('Daily Fund Inflow and Outflow')

legend('Fund In','Fund Out','Location','best')

set(gca,'FontSize',16,'FontName','Helvetica');
grid on
box on


