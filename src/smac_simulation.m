%% Clear all variables and close figures
clc
clear all
close all

%% Parameter settings
Num_nodes_ser = 5:5:100; % Set the range of the number of nodes
Sim_times = 3; % Number of Monte Carlo simulation repetitions
T_Energy_total_SM = zeros(1,length(Num_nodes_ser)); % Array to store total energy consumption for each node count
T_Collision_total_SM = zeros(1,length(Num_nodes_ser)); % Array to store total number of collisions for each node count
T_Num_successful_sending_SM = zeros(1,length(Num_nodes_ser)); % Array to store the number of successful transmissions
T_Num_Backoff_SM = zeros(1,length(Num_nodes_ser)); % Array to store the number of backoffs

%% S-MAC parameter settings
Sleep_duration = 5; % Duration of sleep state in time slots
Listen_duration = 15; % Duration of listening state in time slots
P_trans = 0.01; % Probability that each node will generate data in each time slot
Sim_slots = 2000; % Total number of time slots for the simulation
Consume_energy_perdata = 1; % Energy consumed per data unit sent
Consume_energy_cont = 0.5; % Energy consumed during carrier sensing in contention period
Consume_energy_listen = 0.05; % Energy consumed during idle listening
Consume_energy_sleep = 0.01; % Energy consumed during sleep mode (lower than idle listening)

Sleep_cycle_time = Sleep_duration + Listen_duration; % Total cycle time for sleep and listen phases

%% Start the main simulation loop
for C1 = 1:length(Num_nodes_ser) % Loop through different node numbers
    for C2 = 1:Sim_times % Loop through multiple simulation runs for each node number
        %% Initialization of node status and energy consumption
        Num_nodes = Num_nodes_ser(C1); % Set the current number of nodes
        Energy_total_SM = 0; % Initialize total energy consumption for S-MAC
        Collision_total_SM = 0; % Initialize total number of collisions for S-MAC
        Num_successful_sending_SM = 0; % Initialize number of successful transmissions for S-MAC
        Num_Backoff_SM = 0; % Initialize number of backoffs for S-MAC
        Trans_status = zeros(1, Num_nodes); % Transmission status for each node: 0 - idle, 1 - has data to send
        CW = 8 * ones(1, Num_nodes); % Contention window for each node, initialized to 8
        Backoff_Time = -ones(1, Num_nodes); % Backoff timer for each node (-1 indicates not set)
        Last_successful_time = zeros(1, Num_nodes); % Last successful transmission time for each node
        Channel_status = zeros(1, Sim_slots); % Channel status: 0 - idle, 1 - busy
        Transmission_end_time = 0; % Time when the current transmission ends
        Sleep_status = zeros(1, Num_nodes); % Sleep status for each node: 0 - listening, 1 - sleeping

        %% Start the time slot loop for simulation
        for t = 1:Sim_slots
            %% Update channel status
            if t >= Transmission_end_time
                Channel_status(t) = 0; % Channel becomes idle after the transmission ends
            end

            %% Determine sleep or listen state for each node
            for n = 1:Num_nodes
                cycle_phase = mod(t, Sleep_cycle_time); % Determine the current phase of the sleep-listen cycle
                if cycle_phase < Listen_duration
                    Sleep_status(n) = 0; % Node is in listening mode
                else
                    Sleep_status(n) = 1; % Node is in sleep mode
                end
            end

            %% Generate new data packets for nodes that are awake and ready to transmit
            for n = 1:Num_nodes
                if Sleep_status(n) == 0 && Trans_status(n) == 0 && rand() < P_trans
                    if t - Last_successful_time(n) > 2 % Ensure enough idle time (DIFS duration) has passed since the last transmission
                        Trans_status(n) = 1; % Node has data to send
                    end
                end
            end

            %% Nodes with data to send perform carrier sensing and backoff
            Nodes_ready = find(Trans_status == 1 & Sleep_status == 0); % Find nodes that are awake and ready to transmit
            for n = Nodes_ready
                if Backoff_Time(n) == -1 % If the backoff timer is not set
                    if t + 2 <= Sim_slots && all(Channel_status(t:t + 1) == 0) % Check if the channel is idle for DIFS duration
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

            %% Check for nodes whose backoff timers have expired
            Nodes_transmit = find(Backoff_Time == 0); % Find nodes whose backoff timer has reached zero
            if ~isempty(Nodes_transmit)
                if length(Nodes_transmit) == 1 % If only one node is ready to transmit
                    %% Successful transmission
                    n = Nodes_transmit;
                    Energy_total_SM = Energy_total_SM + Consume_energy_perdata; % Energy consumed for successful data transmission
                    Num_successful_sending_SM = Num_successful_sending_SM + 1; % Increment successful transmission count
                    Last_successful_time(n) = t; % Update last successful transmission time for the node
                    Trans_status(n) = 0; % Reset transmission status for the node
                    Backoff_Time(n) = -1; % Reset backoff timer
                    CW(n) = 8; % Reset contention window to minimum value
                    Channel_status(t:t + 5 + 1 + 2 - 1) = 1; % Mark the channel as busy for Data duration + SIFS + ACK
                    Transmission_end_time = t + 5 + 1 + 2; % Update transmission end time
                else % If more than one node is ready to transmit
                    %% Collision occurred
                    Collision_total_SM = Collision_total_SM + 1; % Increment collision count
                    Energy_total_SM = Energy_total_SM + length(Nodes_transmit) * Consume_energy_perdata; % Energy consumed during collision
                    for n = Nodes_transmit
                        if CW(n) < 1024 % If contention window size is less than maximum
                            CW(n) = 2 * CW(n); % Double the contention window size
                        end
                        Backoff_Time(n) = randi([0, CW(n) - 1]); % Set new backoff timer
                        Num_Backoff_SM = Num_Backoff_SM + 1; % Increment backoff count
                    end
                    Channel_status(t:t + 5 - 1) = 1; % Mark the channel as busy for Data duration
                    Transmission_end_time = t + 5; % Update transmission end time
                end
            else % If no node transmits
                Energy_total_SM = Energy_total_SM + Num_nodes * Consume_energy_listen; % Energy consumed during idle listening for all nodes
            end

            %% Sleep mode energy consumption for nodes in sleep state
            Energy_total_SM = Energy_total_SM + sum(Sleep_status) * Consume_energy_sleep; % Energy consumed by nodes in sleep mode
        end

        %% Update totals for this simulation run (S-MAC)
        T_Energy_total_SM(C1) = T_Energy_total_SM(C1) + Energy_total_SM; % Update total energy consumption
        T_Collision_total_SM(C1) = T_Collision_total_SM(C1) + Collision_total_SM; % Update total collisions
        T_Num_successful_sending_SM(C1) = T_Num_successful_sending_SM(C1) + Num_successful_sending_SM; % Update total successful transmissions
        T_Num_Backoff_SM(C1) = T_Num_Backoff_SM(C1) + Num_Backoff_SM; % Update total backoffs
    end
end

%% Results for S-MAC
T_Energy_avg_SM = T_Energy_total_SM / Sim_times; % Calculate average energy consumption for each node count
T_Collision_avg_SM = T_Collision_total_SM / Sim_times; % Calculate average number of collisions for each node count

%% Display results
disp('Average Energy Consumption per Node Count (S-MAC):');
disp(T_Energy_avg_SM);
disp('Average Number of Collisions per Node Count (S-MAC):');
disp(T_Collision_avg_SM);

%% Plot energy consumption vs number of nodes
figure;
plot(Num_nodes_ser, T_Energy_avg_SM, '-o', 'DisplayName', 'S-MAC', 'LineWidth', 2);
xlabel('Number of Nodes');
ylabel('Total Energy Consumption');
title('S-MAC Energy Consumption Comparison');
grid on;

%% Plot collisions vs number of nodes
figure;
plot(Num_nodes_ser, T_Collision_avg_SM, '-o', 'DisplayName', 'S-MAC', 'LineWidth', 2);
xlabel('Number of Nodes');
ylabel('Total Number of Collisions');
title('S-MAC Collision Comparison');
grid on;