% Improved PEGASIS Protocol Simulation
clc;
clear;
% close all;

tic;  % start timer

n = 100; % total number of nodes
m = 0.1; % important node ratio
a = 1;
Eo = 0.5; % initial energy
xm = 100;
ym = 100; % range of sensing area
sink.x = 50;
sink.y = 50; % location of the base station

ETX = 5*10^(-8); % transmission consumption bit
ERX = 5*10^(-8); % receive consumption bit
EDA = 5*10^(-9); % fusion consumption bit
Efs = 10*0.000000000001; % less than do - free space model energy (distance < do)
Emp = 0.0013*0.000000000001; % larger than do - multi-path model energy (distance >= do)
do = sqrt(Efs / Emp);

rmax = 3000; % maximum number of rounds

% Initialize nodes
for i = 1:n
    S(i).xd = rand(1, 1) * xm;
    S(i).yd = rand(1, 1) * ym;
    S(i).G = 0; % reset cluster head status
    S(i).type = 'N';
    if i > m * n
        S(i).E = Eo; % ordinary nodes
        S(i).ENERGY = 0;
    else
        S(i).E = Eo * (1 + a); % important nodes
        S(i).ENERGY = 1;
    end
end

% Base station
S(n + 1).xd = sink.x;
S(n + 1).yd = sink.y;

% Distance matrix (between nodes)
BS = zeros(n, n);
RS = zeros(1, n);
for i = 1:n
    for j = 1:n
        BS(i, j) = sqrt((S(i).xd - S(j).xd)^2 + (S(i).yd - S(j).yd)^2);
    end
    RS(i) = sqrt((S(i).xd - S(n + 1).xd)^2 + (S(i).yd - S(n + 1).yd)^2);
end

% Main loop
STATISTICS.energy = zeros(1, rmax + 1);
STATISTICS.DEAD = zeros(1, rmax + 1);
for r = 0:rmax
    if mod(r, 10) == 0
        disp(['Current round: ', num2str(r)]);
    end

    % Reset dead node counters
    dead = 0; dead_a = 0; dead_n = 0; CH = [];
    energy = 0; % total remaining energy

    % Check node status
    for i = 1:n
        if S(i).E <= 0
            dead = dead + 1;
            if S(i).ENERGY == 1
                dead_a = dead_a + 1;
            else
                dead_n = dead_n + 1;
            end
        else
            energy = energy + S(i).E;
            S(i).type = 'N';
            CH = [CH, i];
        end
    end

    STATISTICS.DEAD(r + 1) = dead;
    if r > 0
        STATISTICS.cost_energy(r + 1) = STATISTICS.energy(r) - energy;
    end
    STATISTICS.energy(r + 1) = energy;

    % Chain formation using a greedy approach
    if r > 0 && dead ~= STATISTICS.DEAD(r)
        BS_now = BS(CH, CH);
        RS_now = RS(CH);
        RE = CH;
        Link = [];

        % Start chain from the farthest node from the base station
        [~, ind] = max(RS_now);
        ind = ind(1);
        Link = [Link, CH(ind)];
        RE(RE == CH(ind)) = [];
        Ind = ind;

        while ~isempty(RE)
            temp_D = BS_now(ind, :);
            temp_D(ind) = inf;
            temp_D(Ind) = inf;
            [~, ind] = min(temp_D);
            ind = ind(1);
            Link = [Link, CH(ind)];
            RE(RE == CH(ind)) = [];
            Ind = [Ind, ind];
        end
    end

    % Elect cluster head and transmit data
    countCHs = 0;
    cluster = 1;
    size_CH = length(CH);
    if size_CH > 0
        for i = CH(ceil(rand(1) * size_CH))
            countCHs = countCHs + 1;
            packets_TO_BS = countCHs;
            S(i).type = 'C';
            C(cluster).xd = S(i).xd;
            C(cluster).yd = S(i).yd;

            % Energy consumption for transmission to base station
            distance = sqrt((S(i).xd - S(n + 1).xd)^2 + (S(i).yd - S(n + 1).yd)^2);
            if distance > do
                S(i).E = S(i).E - ((ETX + EDA) * 4000 + Emp * 4000 * distance^4);
            else
                S(i).E = S(i).E - ((ETX + EDA) * 4000 + Efs * 4000 * distance^2);
            end
            cluster = cluster + 1;
        end
    end

    % Normal node data transmission
    for i = 1:n
        if S(i).type == 'N' && S(i).E > 0
            min_dis = RS(i);
            if min_dis > do
                S(i).E = S(i).E - (ETX * 4000 + Emp * 4000 * min_dis^4);
            else
                S(i).E = S(i).E - (ETX * 4000 + Efs * 4000 * min_dis^2);
            end
        end
    end
    % Ensure energy is not negative
    for i = 1:n
        if S(i).E < 0
            S(i).E = 0;
        end
    end

    disp(['Energy: ', num2str(S(i).E)]);
end

elapsedTime = toc;  % end timer
fprintf('Elapsed time is %.2f seconds.\n', elapsedTime);

% Plot total energy consumed by nodes in each round
figure;
plot(0:rmax, STATISTICS.energy(1) - STATISTICS.energy, 'LineWidth', 2, 'LineStyle', '--');
xlabel('Number of Rounds (Improved)');
ylabel('Total Energy Consumed (J)');
title('Total Energy Consumed by Nodes vs. Number of Rounds');
hold on;

% Plot number of Dead Nodes in each round on the same figure
yyaxis right;
plot(0:rmax, STATISTICS.DEAD, 'LineWidth', 2);
ylabel('Number of Dead Nodes');
legend('Total Energy Consumed', 'Number of Dead Nodes');
title('Total Energy Consumed and Number of Dead Nodes vs. Number of Rounds');
grid on;