%% Clear variables
clc
clear all
close all

%% Node number and Monte Carlo simulations settings
Num_nodes_ser = 5:5:100; % Node number setting
Sim_times = 3; % Monte Carlo simulation times

%% Storage space initialization
T_Energy_total = zeros(1, length(Num_nodes_ser)); % Total energy consumption for CSMA/CA
T_Collision_total = zeros(1, length(Num_nodes_ser)); % Total number of collisions for CSMA/CA
T_Num_successful_sending = zeros(1, length(Num_nodes_ser)); % Successful sending times for CSMA/CA
T_Num_Backoff = zeros(1, length(Num_nodes_ser)); % Backoff count for CSMA/CA

%% Parameter settings - Energy model
Consume_energy_perdata = 1;      % Energy consumed per data unit sent
Consume_energy_cont = 0.5;       % Carrier sensing energy consumption during contention period
Consume_energy_listen = 0.05;    % Idle listening energy consumption

%% Set the same simulation timeslot length for CSMA/CA
Sim_slots = 2000; % Total simulation timeslot length

%% Start big loop for CSMA/CA Simulation
for C1 = 1:length(Num_nodes_ser) % Traverse the number of nodes
    for C2 = 1:Sim_times
        %% Parameter settings
        Num_nodes = Num_nodes_ser(C1);   % Number of nodes
        SlotTime = 1;                    % Slot time duration
        DIFS = 2;                        % DIFS duration in slots
        SIFS = 1;                        % SIFS duration in slots
        ACK = 2;                         % ACK frame duration in slots
        DATA_duration = 5;               % Data frame duration in slots
        P_trans = 0.01;                  % Probability that each node will generate data in each time slot
        CW_min = 8;                      % Minimum contention window size
        CW_max = 1024;                   % Maximum contention window size
        Retrans_max = 4;                 % Maximum retransmission attempts per packet

        %% Simulation variable initialization for CSMA/CA
        Energy_total = 0;                % Total energy consumed for CSMA/CA
        Collision_total = 0;             % Total number of collisions for CSMA/CA
        Num_successful_sending = 0;      % Successful sending times for CSMA/CA
        Num_Backoff = 0;                 % Count of backoff times for CSMA/CA
        
        % Per-node variables (used for CSMA/CA)
        CW = CW_min * ones(1, Num_nodes);          % Contention window for each node
        Backoff_Time = -ones(1, Num_nodes);        % Backoff timer for each node (-1 indicates not set)
        Trans_status = zeros(1, Num_nodes);        % 0: idle, 1: has data to send
        Retransmissions = zeros(1, Num_nodes);     % Retransmission attempts per node
        Channel_status = zeros(1, Sim_slots);      % Channel status: 0 - idle, 1 - busy
        Transmission_end_time = 0;                 % Time when the current transmission ends
        Last_successful_time = zeros(1, Num_nodes); % Last successful transmission time for each node

        %% Start simulation loop for CSMA/CA
        for t = 1:Sim_slots
            %% Update channel status
            if t >= Transmission_end_time
                Channel_status(t) = 0; % Channel becomes idle
            end

            %% Generate new data packets for CSMA/CA
            for n = 1:Num_nodes
                if Trans_status(n) == 0 && rand() < P_trans
                    if t - Last_successful_time(n) > DIFS
                        Trans_status(n) = 1; % Node has data to send
                    end
                end
            end

            %% Nodes with data to send perform carrier sensing and backoff (CSMA/CA)
            Nodes_ready = find(Trans_status == 1);
            for n = Nodes_ready
                if Backoff_Time(n) == -1
                    if t + DIFS <= Sim_slots && all(Channel_status(t:t + DIFS - 1) == 0)
                        Backoff_Time(n) = randi([0, CW(n) - 1]); % Set backoff timer
                    else
                        Energy_total = Energy_total + Consume_energy_listen; % Idle listening energy
                    end
                else
                    if Channel_status(t) == 0
                        Backoff_Time(n) = Backoff_Time(n) - 1;
                        Energy_total = Energy_total + Consume_energy_cont; % Carrier sensing energy
                    else
                        Energy_total = Energy_total + Consume_energy_listen; % Idle listening energy
                    end
                end
            end

            %% Check for nodes whose backoff timers have expired (CSMA/CA)
            Nodes_transmit = find(Backoff_Time == 0);
            if ~isempty(Nodes_transmit)
                if length(Nodes_transmit) == 1
                    %% Successful transmission (CSMA/CA)
                    n = Nodes_transmit;
                    Energy_total = Energy_total + Consume_energy_perdata;
                    Num_successful_sending = Num_successful_sending + 1;
                    Last_successful_time(n) = t;
                    Trans_status(n) = 0;
                    Backoff_Time(n) = -1;
                    CW(n) = CW_min; % Reset contention window
                    Retransmissions(n) = 0;
                    Channel_status(t:t + DATA_duration + SIFS + ACK - 1) = 1;
                    Transmission_end_time = t + DATA_duration + SIFS + ACK;
                else
                    %% Collision occurred (CSMA/CA)
                    Collision_total = Collision_total + 1;
                    Energy_total = Energy_total + length(Nodes_transmit) * Consume_energy_perdata;
                    for n = Nodes_transmit
                        Retransmissions(n) = Retransmissions(n) + 1;
                        if Retransmissions(n) < Retrans_max
                            CW(n) = min(2 * CW(n), CW_max);
                            Backoff_Time(n) = randi([0, CW(n) - 1]);
                            Num_Backoff = Num_Backoff + 1;
                        else
                            Trans_status(n) = 0;
                            Backoff_Time(n) = -1;
                            CW(n) = CW_min;
                            Retransmissions(n) = 0;
                        end
                    end
                    Channel_status(t:t + DATA_duration - 1) = 1;
                    Transmission_end_time = t + DATA_duration;
                end
            else
                Energy_total = Energy_total + Num_nodes * Consume_energy_listen;
            end
        end

        %% Update totals for this simulation run (CSMA/CA)
        T_Energy_total(C1) = T_Energy_total(C1) + Energy_total;
        T_Collision_total(C1) = T_Collision_total(C1) + Collision_total;
        T_Num_successful_sending(C1) = T_Num_successful_sending(C1) + Num_successful_sending;
        T_Num_Backoff(C1) = T_Num_Backoff(C1) + Num_Backoff;
    end
end

%% Results for CSMA/CA
T_Energy_avg = T_Energy_total / Sim_times;
T_Collision_avg = T_Collision_total / Sim_times;
T_Num_successful_avg = T_Num_successful_sending / Sim_times;
T_Num_Backoff_avg = T_Num_Backoff / Sim_times;

%% Display results for CSMA/CA
disp('Average Energy Consumption per Node Count (CSMA/CA):');
disp(T_Energy_avg);
disp('Average Number of Collisions per Node Count (CSMA/CA):');
disp(T_Collision_avg);
disp('Average Successful Transmissions per Node Count (CSMA/CA):');
disp(T_Num_successful_avg);
disp('Average Number of Backoffs per Node Count (CSMA/CA):');
disp(T_Num_Backoff_avg);

%% 绘制能量消耗随节点数量变化的图表 (CSMA/CA)
figure;
plot(Num_nodes_ser, T_Energy_avg, '-x', 'DisplayName', 'CSMA/CA', 'LineWidth', 2); % CSMA/CA energy consumption
xlabel('节点数量');
ylabel('总能量消耗');
title('CSMA/CA 能量消耗随节点数量变化');
legend('show');
grid on;

%% 绘制冲突次数随节点数量变化的图表 (CSMA/CA)
figure;
plot(Num_nodes_ser, T_Collision_avg, '-x', 'DisplayName', 'CSMA/CA', 'LineWidth', 2); % CSMA/CA collisions
xlabel('节点数量');
ylabel('总冲突次数');
title('CSMA/CA 冲突次数随节点数量变化');
legend('show');
grid on;

%% 绘制成功发送次数随节点数量变化的图表 (CSMA/CA)
figure;
plot(Num_nodes_ser, T_Num_successful_avg, '-x', 'DisplayName', 'CSMA/CA', 'LineWidth', 2); % CSMA/CA successful transmissions
xlabel('节点数量');
ylabel('成功发送次数');
title('CSMA/CA 成功发送次数随节点数量变化');
legend('show');
grid on;
