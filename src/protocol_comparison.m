%% Clear all variables and close figures
clc
clear all
close all

%% Node number and Monte Carlo simulations settings
Num_nodes_ser = 5:5:100; % Set the range of the number of nodes for simulation
Sim_times = 3; % Number of Monte Carlo simulation repetitions

%% Storage space initialization for both CSMA/CA and S-MAC
T_Energy_total = zeros(1, length(Num_nodes_ser)); % Array to store total energy consumption for CSMA/CA
T_Collision_total = zeros(1, length(Num_nodes_ser)); % Array to store total number of collisions for CSMA/CA
T_Num_successful_sending = zeros(1, length(Num_nodes_ser)); % Array to store successful sending times for CSMA/CA
T_Num_Backoff = zeros(1, length(Num_nodes_ser)); % Array to store backoff counts for CSMA/CA

T_Energy_total_SM = zeros(1, length(Num_nodes_ser)); % Array to store total energy consumption for S-MAC
T_Collision_total_SM = zeros(1, length(Num_nodes_ser)); % Array to store total number of collisions for S-MAC
T_Num_successful_sending_SM = zeros(1, length(Num_nodes_ser)); % Array to store successful sending times for S-MAC
T_Num_Backoff_SM = zeros(1, length(Num_nodes_ser)); % Array to store backoff counts for S-MAC

%% Parameter settings - Energy model
Consume_energy_perdata = 1; % Energy consumed per data unit sent
Consume_energy_cont = 0.5; % Energy consumed during carrier sensing in contention period
Consume_energy_listen = 0.05; % Energy consumed during idle listening
Consume_energy_sleep = 0.01; % Energy consumed during sleep mode (lower than idle listening)

%% Set the same simulation timeslot length for both protocols
Sim_slots = 2000; % Total number of time slots for the simulation

%% Start the main loop for CSMA/CA and S-MAC Simulation
for C1 = 1:length(Num_nodes_ser) % Loop through different node numbers
    for C2 = 1:Sim_times % Loop through multiple simulation runs for each node number
        %% Parameter settings
        Num_nodes = Num_nodes_ser(C1); % Set the current number of nodes
        SlotTime = 1; % Slot time duration (time unit for each operation)
        DIFS = 2; % DIFS (Distributed Inter-Frame Space) duration in slots
        SIFS = 1; % SIFS (Short Inter-Frame Space) duration in slots
        ACK = 2; % ACK frame duration in slots
        DATA_duration = 5; % Data frame duration in slots
        P_trans = 0.01; % Probability that each node will generate data in each time slot
        CW_min = 8; % Minimum contention window size
        CW_max = 1024; % Maximum contention window size
        Retrans_max = 4; % Maximum retransmission attempts per packet

        % S-MAC specific parameters
        Sleep_duration = 5; % Duration of sleep in time slots for S-MAC
        Listen_duration = 15; % Duration of listening in time slots for S-MAC
        Sleep_cycle_time = Sleep_duration + Listen_duration; % Total sleep-listen cycle time
        
        %% Simulation variable initialization for CSMA/CA
        Energy_total = 0; % Initialize total energy consumed for CSMA/CA
        Collision_total = 0; % Initialize total number of collisions for CSMA/CA
        Num_successful_sending = 0; % Initialize successful sending times for CSMA/CA
        Num_Backoff = 0; % Initialize backoff count for CSMA/CA
        
        %% Simulation variable initialization for S-MAC
        Energy_total_SM = 0; % Initialize total energy consumed for S-MAC
        Collision_total_SM = 0; % Initialize total number of collisions for S-MAC
        Num_successful_sending_SM = 0; % Initialize successful sending times for S-MAC
        Num_Backoff_SM = 0; % Initialize backoff count for S-MAC
        
        % Per-node variables (used for both protocols)
        CW = CW_min * ones(1, Num_nodes); % Contention window for each node, initialized to CW_min
        Backoff_Time = -ones(1, Num_nodes); % Backoff timer for each node (-1 indicates not set)
        Trans_status = zeros(1, Num_nodes); % Transmission status for each node: 0 - idle, 1 - has data to send
        Retransmissions = zeros(1, Num_nodes); % Retransmission attempts per node
        Channel_status = zeros(1, Sim_slots); % Channel status: 0 - idle, 1 - busy
        Transmission_end_time = 0; % Time when the current transmission ends
        Last_successful_time = zeros(1, Num_nodes); % Last successful transmission time for each node
        
        % S-MAC sleep-listen cycle variables
        Sleep_status = zeros(1, Num_nodes); % Sleep status for each node: 0 - listening, 1 - sleeping
        
        %% Start simulation loop for CSMA/CA and S-MAC
        for t = 1:Sim_slots % Loop through each time slot
            %% Update channel status
            if t >= Transmission_end_time
                Channel_status(t) = 0; % Channel becomes idle when transmission ends
            end

            %% Generate new data packets for CSMA/CA
            for n = 1:Num_nodes
                if Trans_status(n) == 0 && rand() < P_trans % Check if node is idle and decides to send data
                    if t - Last_successful_time(n) > DIFS % Ensure enough idle time has passed (DIFS)
                        Trans_status(n) = 1; % Node has data to send
                    end
                end
            end

            %% Nodes with data to send perform carrier sensing and backoff (CSMA/CA)
            Nodes_ready = find(Trans_status == 1); % Find nodes that are ready to transmit
            for n = Nodes_ready
                if Backoff_Time(n) == -1 % If the backoff timer is not set
                    if t + DIFS <= Sim_slots && all(Channel_status(t:t + DIFS - 1) == 0) % Check if the channel is idle for DIFS duration
                        Backoff_Time(n) = randi([0, CW(n) - 1]); % Set the backoff timer for the node
                    else
                        Energy_total = Energy_total + Consume_energy_listen; % Energy consumed during idle listening
                    end
                else % If the backoff timer is set
                    if Channel_status(t) == 0 % If the channel is idle
                        Backoff_Time(n) = Backoff_Time(n) - 1; % Decrease the backoff timer
                        Energy_total = Energy_total + Consume_energy_cont; % Energy consumed during carrier sensing
                    else % If the channel is busy
                        Energy_total = Energy_total + Consume_energy_listen; % Energy consumed during idle listening
                    end
                end
            end

            %% Check for nodes whose backoff timers have expired (CSMA/CA)
            Nodes_transmit = find(Backoff_Time == 0); % Find nodes whose backoff timer has reached zero
            if ~isempty(Nodes_transmit)
                if length(Nodes_transmit) == 1 % If only one node is ready to transmit
                    %% Successful transmission (CSMA/CA)
                    n = Nodes_transmit;
                    Energy_total = Energy_total + Consume_energy_perdata; % Energy consumed for successful data transmission
                    Num_successful_sending = Num_successful_sending + 1; % Increment successful transmission count
                    Last_successful_time(n) = t; % Update last successful transmission time for the node
                    Trans_status(n) = 0; % Reset transmission status for the node
                    Backoff_Time(n) = -1; % Reset backoff timer
                    CW(n) = CW_min; % Reset contention window to minimum value
                    Retransmissions(n) = 0; % Reset retransmission attempts
                    Channel_status(t:t + DATA_duration + SIFS + ACK - 1) = 1; % Mark the channel as busy for Data duration + SIFS + ACK
                    Transmission_end_time = t + DATA_duration + SIFS + ACK; % Update transmission end time
                else % If more than one node is ready to transmit
                    %% Collision occurred (CSMA/CA)
                    Collision_total = Collision_total + 1; % Increment collision count
                    Energy_total = Energy_total + length(Nodes_transmit) * Consume_energy_perdata; % Energy consumed during collision
                    for n = Nodes_transmit
                        Retransmissions(n) = Retransmissions(n) + 1; % Increment retransmission attempts
                        if Retransmissions(n) < Retrans_max % If retransmission limit is not reached
                            CW(n) = min(2 * CW(n), CW_max); % Double the contention window size
                            Backoff_Time(n) = randi([0, CW(n) - 1]); % Set new backoff timer
                            Num_Backoff = Num_Backoff + 1; % Increment backoff count
                        else % If retransmission limit is reached
                            Trans_status(n) = 0; % Reset transmission status
                            Backoff_Time(n) = -1; % Reset backoff timer
                            CW(n) = CW_min; % Reset contention window to minimum value
                            Retransmissions(n) = 0; % Reset retransmission attempts
                        end
                    end
                    Channel_status(t:t + DATA_duration - 1) = 1; % Mark the channel as busy for Data duration
                    Transmission_end_time = t + DATA_duration; % Update transmission end time
                end
            else % If no node transmits
                Energy_total = Energy_total + Num_nodes * Consume_energy_listen; % Energy consumed during idle listening for all nodes
            end

            %% S-MAC sleep-listen cycle and energy calculation
            for n = 1:Num_nodes
                % Calculate current cycle phase for S-MAC
                cycle_phase = mod(t, Sleep_cycle_time); % Determine the current phase of the sleep-listen cycle
                if cycle_phase < Listen_duration
                    Sleep_status(n) = 0; % Node is in listening mode
                else
                    Sleep_status(n) = 1; % Node is in sleep mode
                end
            end

            %% Generate new data packets for nodes that are awake (S-MAC)
            for n = 1:Num_nodes
                if Sleep_status(n) == 0 && Trans_status(n) == 0 && rand() < P_trans % Check if node is awake and decides to send data
                    if t - Last_successful_time(n) > DIFS % Ensure enough idle time has passed (DIFS)
                        Trans_status(n) = 1; % Node has data to send
                    end
                end
            end

            %% Nodes with data to send perform carrier sensing and backoff (S-MAC)
            Nodes_ready = find(Trans_status == 1 & Sleep_status == 0); % Find nodes that are awake and ready to transmit
            for n = Nodes_ready
                if Backoff_Time(n) == -1 % If the backoff timer is not set
                    if t + DIFS <= Sim_slots && all(Channel_status(t:t + DIFS - 1) == 0) % Check if the channel is idle for DIFS duration
                        Backoff_Time(n) = randi([0, CW(n) - 1]); % Set the backoff timer for the node
                    else
                        Energy_total_SM = Energy_total_SM + Consume_energy_listen; % Energy consumed during idle listening
                    end
                else % If the backoff timer is set
                    if Channel_status(t) == 0 % If the channel is idle
                        Backoff_Time(n) = Backoff_Time(n) - 1; % Decrease the backoff timer
                        Energy_total_SM = Energy_total_SM + Consume_energy_cont; % Energy consumed during carrier sensing
                    else % If the channel is busy
                        Energy_total_SM = Energy_total_SM + Consume_energy_listen; % Energy consumed during idle listening
                    end
                end
            end

            %% Check for nodes whose backoff timers have expired (S-MAC)
            Nodes_transmit = find(Backoff_Time == 0); % Find nodes whose backoff timer has reached zero
            if ~isempty(Nodes_transmit)
                if length(Nodes_transmit) == 1 % If only one node is ready to transmit
                    %% Successful transmission (S-MAC)
                    n = Nodes_transmit;
                    Energy_total_SM = Energy_total_SM + Consume_energy_perdata; % Energy consumed for successful data transmission
                    Num_successful_sending_SM = Num_successful_sending_SM + 1; % Increment successful transmission count
                    Last_successful_time(n) = t; % Update last successful transmission time for the node
                    Trans_status(n) = 0; % Reset transmission status for the node
                    Backoff_Time(n) = -1; % Reset backoff timer
                    CW(n) = CW_min; % Reset contention window to minimum value
                    Retransmissions(n) = 0; % Reset retransmission attempts
                    Channel_status(t:t + DATA_duration + SIFS + ACK - 1) = 1; % Mark the channel as busy for Data duration + SIFS + ACK
                    Transmission_end_time = t + DATA_duration + SIFS + ACK; % Update transmission end time
                else % If more than one node is ready to transmit
                    %% Collision occurred (S-MAC)
                    Collision_total_SM = Collision_total_SM + 1; % Increment collision count
                    Energy_total_SM = Energy_total_SM + length(Nodes_transmit) * Consume_energy_perdata; % Energy consumed during collision
                    for n = Nodes_transmit
                        Retransmissions(n) = Retransmissions(n) + 1; % Increment retransmission attempts
                        if Retransmissions(n) < Retrans_max % If retransmission limit is not reached
                            CW(n) = min(2 * CW(n), CW_max); % Double the contention window size
                            Backoff_Time(n) = randi([0, CW(n) - 1]); % Set new backoff timer
                            Num_Backoff_SM = Num_Backoff_SM + 1; % Increment backoff count
                        else % If retransmission limit is reached
                            Trans_status(n) = 0; % Reset transmission status
                            Backoff_Time(n) = -1; % Reset backoff timer
                            CW(n) = CW_min; % Reset contention window to minimum value
                            Retransmissions(n) = 0; % Reset retransmission attempts
                        end
                    end
                    Channel_status(t:t + DATA_duration - 1) = 1; % Mark the channel as busy for Data duration
                    Transmission_end_time = t + DATA_duration; % Update transmission end time
                end
            else % If no node transmits
                Energy_total_SM = Energy_total_SM + Num_nodes * Consume_energy_listen; % Energy consumed during idle listening for all nodes
            end

            %% Sleep mode energy consumption for sleeping nodes (S-MAC)
            Energy_total_SM = Energy_total_SM + sum(Sleep_status) * Consume_energy_sleep; % Energy consumed by nodes in sleep mode
        end

        %% Update totals for this simulation run (CSMA/CA)
        T_Energy_total(C1) = T_Energy_total(C1) + Energy_total; % Update total energy consumption for CSMA/CA
        T_Collision_total(C1) = T_Collision_total(C1) + Collision_total; % Update total collisions for CSMA/CA
        T_Num_successful_sending(C1) = T_Num_successful_sending(C1) + Num_successful_sending; % Update total successful transmissions for CSMA/CA
        T_Num_Backoff(C1) = T_Num_Backoff(C1) + Num_Backoff; % Update total backoffs for CSMA/CA
        
        %% Update totals for this simulation run (S-MAC)
        T_Energy_total_SM(C1) = T_Energy_total_SM(C1) + Energy_total_SM; % Update total energy consumption for S-MAC
        T_Collision_total_SM(C1) = T_Collision_total_SM(C1) + Collision_total_SM; % Update total collisions for S-MAC
        T_Num_successful_sending_SM(C1) = T_Num_successful_sending_SM(C1) + Num_successful_sending_SM; % Update total successful transmissions for S-MAC
        T_Num_Backoff_SM(C1) = T_Num_Backoff_SM(C1) + Num_Backoff_SM; % Update total backoffs for S-MAC
    end
end

%% Results for CSMA/CA
T_Energy_avg = T_Energy_total / Sim_times; % Calculate average energy consumption for CSMA/CA
T_Collision_avg = T_Collision_total / Sim_times; % Calculate average number of collisions for CSMA/CA
T_Num_successful_avg = T_Num_successful_sending / Sim_times; % Calculate average number of successful transmissions for CSMA/CA
T_Num_Backoff_avg = T_Num_Backoff / Sim_times; % Calculate average number of backoffs for CSMA/CA

%% Results for S-MAC
T_Energy_avg_SM = T_Energy_total_SM / Sim_times; % Calculate average energy consumption for S-MAC
T_Collision_avg_SM = T_Collision_total_SM / Sim_times; % Calculate average number of collisions for S-MAC
T_Num_successful_avg_SM = T_Num_successful_sending_SM / Sim_times; % Calculate average number of successful transmissions for S-MAC
T_Num_Backoff_avg_SM = T_Num_Backoff_SM / Sim_times; % Calculate average number of backoffs for S-MAC

%% Display results for CSMA/CA
disp('Average Energy Consumption per Node Count (CSMA/CA):');
disp(T_Energy_avg);
disp('Average Number of Collisions per Node Count (CSMA/CA):');
disp(T_Collision_avg);
disp('Average Successful Transmissions per Node Count (CSMA/CA):');
disp(T_Num_successful_avg);
disp('Average Number of Backoffs per Node Count (CSMA/CA):');
disp(T_Num_Backoff_avg);

%% Display results for S-MAC
disp('Average Energy Consumption per Node Count (S-MAC):');
disp(T_Energy_avg_SM);
disp('Average Number of Collisions per Node Count (S-MAC):');
disp(T_Collision_avg_SM);
disp('Average Successful Transmissions per Node Count (S-MAC):');
disp(T_Num_successful_avg_SM);
disp('Average Number of Backoffs per Node Count (S-MAC):');
disp(T_Num_Backoff_avg_SM);

%% Plot energy consumption vs number of nodes (S-MAC vs CSMA/CA)
figure;
plot(Num_nodes_ser, T_Energy_avg_SM, '-o', 'DisplayName', 'S-MAC', 'LineWidth', 2); % Plot energy consumption for S-MAC
hold on;
plot(Num_nodes_ser, T_Energy_avg, '-x', 'DisplayName', 'CSMA/CA', 'LineWidth', 2); % Plot energy consumption for CSMA/CA
xlabel('Number of Nodes');
ylabel('Total Energy Consumption');
title('S-MAC vs CSMA/CA Energy Consumption Comparison');
legend('show');
grid on;

%% Plot collisions vs number of nodes (S-MAC vs CSMA/CA)
figure;
plot(Num_nodes_ser, T_Collision_avg_SM, '-o', 'DisplayName', 'S-MAC', 'LineWidth', 2); % Plot collisions for S-MAC
hold on;
plot(Num_nodes_ser, T_Collision_avg, '-x', 'DisplayName', 'CSMA/CA', 'LineWidth', 2); % Plot collisions for CSMA/CA
xlabel('Number of Nodes');
ylabel('Total Number of Collisions');
title('S-MAC vs CSMA/CA Collision Comparison');
legend('show');
grid on;

%% Plot successful transmissions vs number of nodes (S-MAC vs CSMA/CA)
figure;
plot(Num_nodes_ser, T_Num_successful_avg_SM, '-o', 'DisplayName', 'S-MAC', 'LineWidth', 2); % Plot successful transmissions for S-MAC
hold on;
plot(Num_nodes_ser, T_Num_successful_avg, '-x', 'DisplayName', 'CSMA/CA', 'LineWidth', 2); % Plot successful transmissions for CSMA/CA
xlabel('Number of Nodes');
ylabel('Successful Transmissions');
title('S-MAC vs CSMA/CA Successful Transmission Comparison');
legend('show');
grid on;

%% Plot backoffs vs number of nodes (S-MAC vs CSMA/CA)
figure;
plot(Num_nodes_ser, T_Num_Backoff_avg_SM, '-o', 'DisplayName', 'S-MAC', 'LineWidth', 2); % Plot backoffs for S-MAC
hold on;
plot(Num_nodes_ser, T_Num_Backoff_avg, '-x', 'DisplayName', 'CSMA/CA', 'LineWidth', 2); % Plot backoffs for CSMA/CA
xlabel('Number of Nodes');
ylabel('Backoffs');
title('S-MAC vs CSMA/CA Backoffs Comparison');
legend('show');
grid on;