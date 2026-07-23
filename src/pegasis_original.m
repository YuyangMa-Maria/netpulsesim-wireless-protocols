clc
clear
close all

tic;  % start timer

n = 100; % total number of nodes
m=0.1; % important node ratio
a=1;
Eo=0.5; % initial energy
xm=100;
ym=100; % range of sensing area
sink.x=50;
sink.y=50; % location of the base station
ETX=5*10^(-8); % transmission consumption bit
ERX = 5*10^(-8); % receive consumption bit
EDA = 5*10^(-9); % fusion consumption bit
Efs = 10*0.000000000001;%less than do
Emp = 0.0013*0.000000000001;%larger than do
do = sqrt(Efs/Emp);
rmax=2000; % maximum number of rounds
% bit counter transmitted to base station and cluster head
packets_TO_BS = 0;
packets_TO_CH = 0;

isio=0; % =0 means no drawing, =1 means drawing
for i=1:n
    S(i).xd=rand(1,1)*xm;
    XR(i)=S(i).xd;
    S(i).yd=rand(1,1)*ym;
    YR(i)=S(i).yd;
    S(i).G=0; % this variable becomes 0 at the end of each cycle
    S(i).type='N';
    temp_rnd0=i;
    if temp_rnd0>=m*n+1 % the next 90 are o nodes
        S(i).E=Eo; % initial energy
        S(i).ENERGY=0;
        plot(S(i).xd,S(i).yd,'om')
        hold on
    end
    if temp_rnd0<m*n+1 % the next 10 are + nodes
        S(i).E=Eo*(1+a); % the initial energy is twice that of ordinary nodes
        S(i).ENERGY=1;
        plot(S(i).xd,S(i).yd,'+b')
        hold on
    end
end
S(n+1).xd=sink.x;
S(n+1).yd=sink.y;
plot(S(n+1).xd,S(n+1).yd,'xr')
BS=zeros(n,n);
for i=1:n
    for j=1:n
        BS(i,j)=sqrt((S(i).xd-(S(j).xd))^2+(S(i).yd-(S(j).yd))^2);
    end
end
RS=zeros(1,n);
for i=1:n
    RS(i)=sqrt((S(i).xd-(S(n+1).xd))^2+(S(i).yd-(S(n+1).yd))^2);
end

STATISTICS.energy = zeros(1, rmax+1); % Initialize total energy array
STATISTICS.energy(1) = sum([S.E]); % Initial energy is the sum of all nodes

for r=0:rmax
    if(mod(r, round(10) ) == 0)
        disp([' The current number of iterations is ',num2str(r)])
    end
    if isio==1
        for i=1:n
            temp_rnd0=i;
            if temp_rnd0>=m*n+1 % the next 90 are o nodes
                plot(S(i).xd,S(i).yd,'om')
                hold on
            end
            if temp_rnd0<m*n+1 % the next 10 are + nodes
                plot(S(i).xd,S(i).yd,'+b')
                hold on
            end
        end
        plot(S(n+1).xd,S(n+1).yd,'xr')
    end

    % Judge node death
    dead = 0; dead_a=0; dead_n=0; energy = 0; CH=[];
    for i=1:n
        if S(i).E<=0
            if isio==1
                plot(S(i).xd,S(i).yd,'red.')
            end
            dead=dead+1;
            if S(i).ENERGY==1
                dead_a=dead_a+1; % number of important node deaths
            end
            if S(i).ENERGY==0
                dead_n=dead_n+1; % number of common node deaths
            end
            hold on
        end
        if S(i).E > 0
            energy = energy + S(i).E; % count the total energy sum of nodes in each round
            S(i).type = 'N';
            CH=[CH,i];
        end
    end
    STATISTICS.DEAD(r+1) = dead;
    STATISTICS.energy(r+1) = energy; % Update total energy for the current round

    if r>0
        STATISTICS.cost_energy(r+1)=STATISTICS.energy(r)-energy;
    end
    if energy>0
        %Every time a node dies, the chain is rebuilt
        if r<=1
            BS_now=BS(CH,CH);
            RS_now=RS(CH);
            RE=CH;% points to be selected
            Link=[];
            [~,ind]=max(RS_now);% the point with the largest distance from the base station
            ind=ind(1);
            Link=[Link,CH(ind)];% put in the link as the first value
            RE(RE==CH(ind))=[];
            Ind=ind;% Put the selected points into the selected point set Ind
            while ~isempty(RE)% if RE is not empty
                temp_D=BS_now(ind,:);% Extract the distance between the current point and other survival points
                temp_D(ind)=inf;% Assign the distance between the current point and the current point as infinity
                temp_D(Ind)=inf;% Assign the distance between the current point and the previously selected point as infinity
                [~,ind]=min(temp_D);
                ind=ind(1);
                Link=[Link,CH(ind)];% Add the selected point to link
                RE(RE==CH(ind))=[];% delete the current point ind from the candidate point RE
                Ind=[Ind,ind];% Add the current point ind to the selected point Ind
            end
        else
            if dead~=STATISTICS.DEAD(r)% when there is death
                BS_now=BS(CH,CH);
                RS_now=RS(CH);
                RE=CH;
                Link=[];
                [~,ind]=max(RS_now);
                ind=ind(1);
                Link=[Link,CH(ind)];
                RE(RE==CH(ind))=[];
                Ind=ind;
                while ~isempty(RE)
                    temp_D=BS_now(ind,:);
                    temp_D(ind)=inf;
                    temp_D(Ind)=inf;
                    [~,ind]=min(temp_D);
                    ind=ind(1);
                    Link=[Link,CH(ind)];
                    RE(RE==CH(ind))=[];
                    Ind=[Ind,ind];
                end
            end
        end
    
        %Elect cluster head node
        countCHs=0;
        cluster=1;
        size_CH=size(CH,2);
        for i=CH(ceil(rand(1)*size_CH))
            temp_rand=rand;
            countCHs=countCHs+1;
            packets_TO_BS=packets_TO_BS+1;
            PACKETS_TO_BS(r+1)=packets_TO_BS;
            S(i).type='C';
            C(cluster).xd=S(i).xd;
            C(cluster).yd=S(i).yd;
        if isio==1
            plot(S(i).xd,S(i).yd,'k*')
        end
        distance=sqrt((S(i).xd-(S(n+1).xd))^2+(S(i).yd-(S(n+1).yd))^2);
        C(cluster).distance=distance;
        C(cluster).id=i;
        X(cluster)=S(i).xd;
        y(cluster)=S(i).yd;
        cluster=cluster+1;
        distanceBroad = sqrt(xm^2+ym^2);
        %Cluster head sends data packet energy consumption to the base station
        if distance>do
            S(i).E=S(i).E-((ETX+EDA)*4000+Emp*4000*distance^4);
        end
        if distance<=do
            S(i).E=S(i).E-((ETX+EDA)*4000+Efs*4000*distance^2);
        end
    end
    Ce=i;% put the cluster head into Ce
    index_Ce=find(Link==Ce);

        %normal node
        for i=1:n
            if S(i).type=='N'&&S(i).E>0
                if cluster-1>=1
                    %Judge the propagation direction of the current node
                    index_P=find(Link==i);
                    if index_Ce>index_P
                        min_dis=sqrt((S(i).xd-(S(CH(index_P+1)).xd))^2+(S(i).yd-(S(index_P+1).yd))^2);
                        min_dis_cluster=CH(index_P+1);
                    else
                        min_dis=sqrt((S(i).xd-(S(CH(index_P-1)).xd))^2+(S(i).yd-(S(index_P-1).yd))^2);
                        min_dis_cluster=CH(index_P-1);
                    end
                    if min_dis>do
                        S(i).E=S(i).E-(ETX*4000+Emp*4000*min_dis^4);
                        % Ensure energy is not negative
                        for i = 1:n
                            if S(i).E < 0
                                S(i).E = 0;
                            end
                        end
                    end
                    if min_dis<=do
                        S(i).E=S(i).E-(ETX*4000+Efs*4000*min_dis^2);
                        % Ensure energy is not negative
                        for i = 1:n
                            if S(i).E < 0
                                S(i).E = 0;
                            end
                        end
                    end
                    if min_dis>0
                        S(min_dis_cluster).E=S(min_dis_cluster).E-(ERX+EDA)*4000;
                        PACKETS_TO_CH(r+1)=n-dead-cluster+1;
                    end
                    S(i).min_dis=min_dis;
                    S(i).min_dis_cluster=min_dis_cluster;
                    packets_TO_CH = packets_TO_CH + 1;
                else
                    %If there is no cluster head in this round, the ordinary node will directly send the data to the base station
                    min_dis = sqrt((S(i).xd-S(n+1).xd)^2 + (S(i).yd-S(n+1).yd)^2);
                    if min_dis > do
                        S(i).E = S(i).E- (ETX*4000 + Emp*4000*min_dis^4);
                    else
                        S(i).E = S(i).E- (ETX*4000 + Efs*4000*min_dis^2);
                    end
                    packets_TO_BS = packets_TO_BS+1;
                end
            end
        end
    end
    if isio==1
        pause(0.01)
    end
    disp(['Energy: ', num2str(S(i).E)]);
    hold off
end

elapsedTime = toc;  % end timer
fprintf('Elapsed time is %.2f seconds.\n', elapsedTime);

% Plot total energy consumed by nodes in each round
figure;
plot(0:rmax, STATISTICS.energy(1) - STATISTICS.energy, 'LineWidth', 2, 'LineStyle', '--');
xlabel('Number of Rounds (Oringinal)');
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
