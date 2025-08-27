% MECE 117, Programing for Engineers
% Nat krah
% Final project, lunar lander

%----------------------%
%     Special Note     %
%----------------------%
% To generate terrain, this program uses the smooth function, which comes
% with the Curve Fitting Toolbox, without this Toolbox, this code will 
% throw a runtime error
% To download the toolbox, run this program and click on the link 
% generated in the error message and it should walk you through 
% downloading it. If not, please email me at nmk9990@rit.edu and
% I'd be happy to try and assist.


% Clear game and window
clear all; close all; clc

%----------------------%
%    Basic Variables   %
%----------------------%

% UI Elements
global fuelBar alt thrustDot

% UI support variables
global fuelPos altPos thrustPos mainThrustPos 

% Ship status
global thrust curFuel maxThrust

%--------------------------%
%  Generate figure Object  %
%--------------------------%

screenSize = get(0, "ScreenSize");

leftFigPos = 0;
bottomFigPos = 0;
figWidth = screenSize(3) - 2 * leftFigPos;
figHeight = screenSize(4) - 2 * bottomFigPos;

figPos = [leftFigPos, bottomFigPos, figWidth, figHeight];
game = figure("Position", figPos, "ToolBar","none", "KeyPressFcn",@buttonPress, "Name","Game", "Color", [1 1 1]);



%----------------------%
%     Game Setup       %
%----------------------%

% Game conditions
win = 0; % boolean, true if won
crashed = 0; % boolean, true is crashed
bounds = 0; % boolean, true if ship left bounds
dt = .05; % Change in time per cycle

% Ship
maxFuel = 8250; % kg
curFuel = maxFuel; % kg
emptyMass = 7000; % kg
curMass = curFuel + emptyMass; % kg
maxThrust = [47000 100]; % N
thrust = [0 0]; % N
mainThrustLoss = 2 *10^-4; % (kg/s) / N
turnThrustLoss = .02; % fuel consumption rate
landingThreshold = 15; % max landing speed, in m/s

% Position variables
gravity = 1.62; % m/s^2
xVel = 50; % m/s
yVel = 0; % m/s
thetaPos = -90; % degrees
thetaVel = 0; % deg / s
thetaAccel = 0; % deg / s^2
xPos = figWidth / 7; % m
yPos = figHeight * 19/20; % m


%----------------%
%   Make Ship    %
%----------------%

landerShape = [-5.042, -4.416, -2.997, 3.001, 4.421, 5.047, 3.488, 2.387, 1.559, 2.324, 1.163, -1.158, -2.319, -1.554, -2.382, -3.484;...
                -3.251, -3.251, -1.794, -1.794, -3.251, -3.251, -.536, 0.009, .009, 1.334, 3.345, 3.345, 1.334, 0.009, 0.009, -.536];

landerScale = figWidth * 0.0017;
LANDER = landerShape * landerScale;

%----------------------------%
%     Create Background      %
%----------------------------%
 
hold on

%Generate terrain
[terrainX, terrainY, xOffset, yUpperLim, terrainResolution] = makeTerrain(figWidth, figHeight);
figWidth = terrainResolution - 2 * xOffset; % Clip ends of terrain to stop funny slopping

createBackground(figWidth, figHeight, 7500); % Create background w/ stars

%Place terrain
area(terrainX, terrainY, "FaceColor", "#94908D", "EdgeColor","none")
ylim([ 0 figHeight])
xlim([ 0 figWidth])
set(gca, 'XTick', [], 'YTick', []) % Turn off scale

% Place ship
landerPatch = patch(LANDER(1,:)+xPos, LANDER(2,:)+yPos, "b");

% Create hud info
createUI(figWidth, figHeight)

% Create a box to display controls
msgfig = msgbox('w: main thrust up; s: main thrust down; a: left turn thrus; d: right turn thrust; q: turn off main boosters; e: turn off turn turn thrust','Controls','modal');
uiwait(msgfig)

%--------------------%
%     Game Loop      %
%--------------------%
while ~win && ~crashed && ~bounds
    
    % Calculate acceleration based on thrust
    if curFuel > 2 % If there is fuel calculate acceleration based on thrust and direction of rocket
        xAccel = (thrust(1)/curMass) * sind(thetaPos);
        yAccel = (thrust(1)/curMass) * cosd(thetaPos) - gravity;
        thetaVel = thrust(2);
    else % Else only accleration is gravity
        xAccel = 0;
        yAccel = -gravity;
        thetaVel = 0;
    end

    % Calculate new fuel
    curFuel = curFuel - abs(thrust(1) * mainThrustLoss) - abs(thrust(2) * turnThrustLoss);

    % Make sure fuel is at least one so UI doesn't break
    if curFuel < 1
        curFuel = 1;
    end

    % calculate velocity based on acceleration
    xVel = xVel + xAccel * dt;
    yVel = yVel + yAccel * dt;

    % calculate position based on velocity
    xPos = (xPos + xVel * dt);
    yPos = (yPos + yVel * dt);
    thetaPos = (thetaPos + thetaVel * dt);

    % Calculate the mass of the lander
    curMass = curFuel + emptyMass;

    % Calculate new lander patch
    turned = [cosd(thetaPos), sind(thetaPos);
             -sind(thetaPos), cosd(thetaPos)];
    LANDER_R = turned * LANDER;

    % Update UI
    updateUI(curFuel/maxFuel, yPos)
    set(landerPatch, "XData", LANDER_R(1,:) + xPos, "YData", LANDER_R(2,:) + yPos)

    % Check if the lander has hit the ground, if so, end game
    [win, crashed, bounds] = checkCollisions(terrainY, LANDER_R, xPos, yPos, xVel, thetaPos, yVel, figWidth, figHeight, landingThreshold);
    
    pause(.02)
end

%---------------------%
%     After Game      %
%---------------------%

% Set end text to what caused the game to end
if crashed == 1
    endText = "You Crashed, Game Over";
elseif bounds
    endText = "You went out of bounds";
else
    endText = "You Landed!";
end

% Gray background
rectangle("Position", [0 0 figWidth figHeight],"FaceColor",[0 0 0], "FaceAlpha",.3)

% Create gray box and text box to display reason game ending
centerRecSize = .6;
centerPos = [(1-centerRecSize)/2 * figWidth, (1-centerRecSize)/2 * figHeight, centerRecSize * figWidth, centerRecSize * figHeight];
rectangle("Position", centerPos, "FaceColor","#949494", "Curvature",[.02 .02])
text(centerPos(1) + centerPos(3)/2, centerPos(2)+centerPos(4)-60, endText, "FontSize",30, "Color",[1 1 1], 'HorizontalAlignment','center')


% Function to deal with button inputs
function buttonPress(~, event)
    % Grab global variables
    global thrust maxThrust
    
    % Set increment values
    mainThrustInc = 4700/2;
    turnThrustInc = 5;

    % Check keypress and change thrust based on what was pressed
    if (event.Key == "w" || event.Key == "uparrow") && thrust(1) < maxThrust(1)
        thrust(1) = thrust(1) + mainThrustInc;

    elseif (event.Key == "s" || event.Key == "downarrow") && thrust(1) > 0
        thrust(1) = thrust(1) - mainThrustInc;

    elseif (event.Key == "a" || event.Key == "leftarrow") && thrust(2) > -maxThrust(2)
        thrust(2) = thrust(2) - turnThrustInc;

    elseif (event.Key == "d" || event.Key == "rightarrow") && thrust(2) < maxThrust(2)
        thrust(2) = thrust(2)  + turnThrustInc;
    elseif (event.Key == "q")
        thrust(1) = 0;
    elseif (event.Key == "e")
        thrust(2) = 0;
    elseif (event.Key == "space")
        thrust(1) = 0;
        thrust(2) = 0;
    end
end

% Function to detect if ship crashed
function [win, crashed, bounds] = checkCollisions(terrainY, LANDER_R, xPos, yPos, xVel, thetaPos, yVel, figWidth, figHeight, landingThreshold)
    win = 0;
    crashed = 0;
    bounds = 0;
    % Iterate over the lander patch
    for c = 1 : 1 : length(LANDER_R)
        xPosition = LANDER_R(1, c) + xPos;
        xPosition = round(xPosition);

        % If the lander is outside of the figure, set bounds to 1 and exit game
        if xPosition < 5 || xPosition > (figWidth - 5) || (LANDER_R(2, c)+yPos) > figHeight
            bounds = 1;
        end

        % Check if the lander position is less than the terrain at a given x valye
        if (LANDER_R(2, c)+yPos) < terrainY(xPosition)

            % If so calculate the total speed of the lander
            speed = sqrt(xVel^2 + yVel^2);

            % If the speed is greater than the threshold value, the lander crashed
            if speed > landingThreshold
                crashed = 1;

            % If the lander is turned far to a side, it crashed
            elseif ~(thetaPos > -90 && thetaPos < 90)
                crashed = 1;
            else % Else it was a successful landing
                win = 1;
            end
        end
    end
end


% Updates the UI to match the current game state and provid user feedback
function updateUI(newFuel, newAlt)
    % Grab global variables
    global fuelBar alt thrustDot maxThrust
    global fuelPos altPos thrustPos thrust mainThrustPos

    % Set position of fuel bar to reflect current fuel
    fuelBar.Position = [fuelPos(1) fuelPos(2) fuelPos(3) fuelPos(4)*newFuel];

    % Check if altitude is above of bellow altitude bar, and set based on
    % results
    if newAlt > (fuelPos(2) + fuelPos(4))
        newAltPos = (fuelPos(2) + fuelPos(4));
    elseif newAlt < fuelPos(2)
        newAltPos = fuelPos(2);
    else
        newAltPos = newAlt;
    end

    % Set altitude UI based on alt pose and inputed newAlt
    alt(1).Position = [altPos(1) newAltPos altPos(3) altPos(4)];
    alt(2).Position = [(altPos(1)+altPos(3)+10) newAltPos+altPos(4)];
    alt(2).String = num2str(round(newAlt)) + "m";

    % Change the position of the thrust dot based on current thrust
    pos = [thrustPos(1) +  1/2 * mainThrustPos(4) * thrust(2)/maxThrust(2), thrustPos(2) + mainThrustPos(4) * thrust(1)/maxThrust(1), thrustPos(3), thrustPos(4)];
    thrustDot.Position = pos;
    
end


% Creates all the UI elemenst ontop of the terrain and background
function createUI(figWidth, figHeight)
    % Grab global variables
    global fuelBar alt thrustDot
    global fuelPos altPos thrustPos mainThrustPos

    % Create fuel box and fill
    fuelLineWidth = 1;
    fuelPos = [(figWidth / 40) (figHeight * 0.0446) (figWidth/60) (figHeight - figHeight * (0.0446 * 2))];

    % Create outer box
    rectangle("Position", fuelPos, "EdgeColor",[1 1 1], "LineWidth",fuelLineWidth)

    % Offset fuel pos for inner box
    fuelPos = [(fuelPos(1) + fuelLineWidth) (fuelPos(2) + fuelLineWidth) ((fuelPos(3) - 2 * fuelLineWidth)) (fuelPos(4) - 2 * fuelLineWidth)];
    fuelBar = rectangle("Position", fuelPos, "FaceColor",[0 0 1]);


    % Create altitude figure
    color = [0 .8 0];
    offset = figWidth * 0.0405;

    % Create main vertical section of altitude
    rectangle("Position",[(fuelPos(1) + offset) fuelPos(2) (figWidth * 0.0027) fuelPos(4)] ...
        , "EdgeColor",color, "FaceColor", color)

    % Create little lines coming off of main vertical section
    numLines = 20;
    for n = 0 : 1 : numLines
        xWidth = fuelPos(3);
        yWidth = 3;
        height = fuelPos(2) + fuelPos(4) * ((n) / numLines) - yWidth;

        % Throught sections of the lines increase their length for ruler athetic
        if (mod(n, numLines / 2) == 0)
            xWidth = xWidth * 5/3;
        elseif (mod(n, numLines / 4) == 0)
            xWidth = xWidth * 4/3;
        end

        % Create rectangle at the position
        rectangle("Position",[(fuelPos(1) + offset) height xWidth yWidth] ...
        , "EdgeColor",color, "FaceColor", color)
    end

    % Calculate the position of the altitude bar and text and create them
    altPos = [(fuelPos(1) + offset + yWidth) (fuelPos(4) + fuelPos(1) - yWidth) xWidth yWidth];
    altBox = rectangle("Position", altPos, "FaceColor",[1 1 1], "EdgeColor", [1 1 1]);
    altText = text(altPos(1) + altPos(3) + 10, altPos(2) + altPos(4), "Altitude", "Color",[1 1 1]);
    
    % Save them in an array for easier access
    alt = [altBox, altText];
    
    % Create the axis for thrust position based on the fig dimensions
    color = "#8EC3E6";
    mainThrustPos = [figWidth*18/20, figHeight * 1/20, figWidth * 0.0027, figHeight * 1/4];
    rectangle("Position", mainThrustPos, "FaceColor", color, "EdgeColor",color)

    turnThrustPos = [mainThrustPos(1) - mainThrustPos(4)/2 + mainThrustPos(3)/2, mainThrustPos(2), mainThrustPos(4), mainThrustPos(3)];
    rectangle("Position", turnThrustPos, "FaceColor", color, "EdgeColor", color)

    % Create the thrust pos dot at the center of the axis
    color = [1 1 1];
    dotSize = [13 13];
    thrustPos = [mainThrustPos(1) + mainThrustPos(3)/2 - dotSize(1)/2, turnThrustPos(2)  + mainThrustPos(3)/2 - dotSize(2)/2, dotSize(1), dotSize(2)];
    thrustDot = rectangle("Position",thrustPos, "FaceColor", color, "EdgeColor",color,"Curvature",[1 1]);
end


% Creates the background
function createBackground(figWidth, figHeight, starRate)
    % Set background to be black
    rectangle("Position", [0, 0, figWidth, figHeight], "FaceColor", [0 0 0]);
    
    % Place stars on background
    %Iterate through the entire screen
    for row = 1 : 1 : figWidth
        for column = 1 : 1 : figHeight

            %Randomize a number
            randNum = randi(starRate);
    
            % If the number is 1
            if randNum == 1
                %Randomize a color
                max = 255;
    
                r = randi([175 max]);
                g = randi([225 max]);
                b = randi([200 max]);
    
                r = r / max;
                g = g / max;
                b = b / max;
        
                % Create a dot there
                rectangle("Position", [row, column, 3, 3], "Curvature",[1, 1], "FaceColor",[r, g, b], "EdgeColor", [r, g, b]);
            end
        end
    end
end


% Generates the terrain
function [terrainX, terrainY, xOffset, yUpperLim, terrainResolution] = makeTerrain(figWidth, figHeight)
    % To see the steps in generating the terrain, set seeTerrain to 1
    % Set stack to true to stack each layer ontop of each other or false to
    % overide each past layer
    seeTerrain = 0;
    stack = 0;
    delay = 1; % How much to wait for each layer

    % Create terrain x and y arrays
    terrainResolution = round(figWidth);
    terrainY = zeros(1, terrainResolution);
    terrainX = zeros(1, terrainResolution);

    % Initial perameters
    maxDifference = 70;
    minDifference = 5;
    intialXWidth = 70;

    % Interate over the x values
    terrainHeight = 0;
    for n = 1 : 1 : terrainResolution
        % If we have reached a place to randomize a new number
        if mod(n, intialXWidth) == 0
            % Add bias for section to be negative in the first half and positive in the second
            posOrNeg = randi(6);
            if n / terrainResolution <= .5
                numSign = 1;
            else
                numSign = -1;
            end

            % Calculate how much to change 
            change = randi([minDifference, maxDifference]) * numSign;

            % Add or subtract changed based on random number 
            if posOrNeg <= 2
                terrainHeight = terrainHeight + change;
            else
                terrainHeight = terrainHeight - change;
            end
        end

        % set x and y values based on calculated terrain height and n
        terrainY(n) = terrainHeight;
        terrainX(n) = n;
    end

    % Display terrain at this point if selected to see terrain generation
    if seeTerrain
        if stack
            hold on
        else
            hold off
        end
        plot(terrainX, terrainY)
        ylim([ -200 figHeight])
        xlim([ 0 figWidth])
        pause(delay)
    end


    % Smoothen out
    terrainY = smooth(terrainY, intialXWidth * 4/3);
    terrainY = smooth(terrainY, intialXWidth * 21/20);

    % Display terrain at this point if selected to see terrain generation
    if seeTerrain            
        plot(terrainX, terrainY)
        ylim([ -200 figHeight])
        xlim([ 0 figWidth])
        pause(delay)
    end


    % Add some large variability to terrain
    for n = 1 : 1 : length(terrainY)
        largeTerRandNum = randi([1 30]);

        if largeTerRandNum == 1
            terrainY(n) = terrainY(n) + 300;
        end
    end

    % Display terrain at this point if selected to see terrain generation
    if seeTerrain            
        plot(terrainX, terrainY)
        ylim([ -200 figHeight])
        xlim([ 0 figWidth])
        pause(delay)
    end


    % Smoothen out terrain
    terrainY = smooth(terrainY, 40);
    terrainY = smooth(terrainY, 35);

    % Display terrain at this point if selected to see terrain generation
    if seeTerrain            
        plot(terrainX, terrainY)
        ylim([ -200 figHeight])
        xlim([ 0 figWidth])
        pause(delay)
    end


    %Add some smaller variability to terrain
    for n = 1 : 1 : length(terrainY)
        randNum = randi([1 10]);

        sign = randi([1 2]);

        if sign == 1
            sign = -1;
        else
            sign = 1;
        end

        if randNum == 1
            terrainY(n) = terrainY(n) + 20 * sign;
        end
    end

    % Display terrain at this point if selected to see terrain generation
    if seeTerrain            
        plot(terrainX, terrainY)
        ylim([ -200 figHeight])
        xlim([ 0 figWidth])
        pause(delay)
    end


    % Smoothen out terrain
    terrainY = smooth(terrainY, 19);

    % Display terrain at this point if selected to see terrain generation
    if seeTerrain            
        plot(terrainX, terrainY)
        ylim([ -200 figHeight])
        xlim([ 0 figWidth])
        pause(delay)
    end


    % Calculate y bounds
    yMin = 0;
    yMax = 0;    

    % Find min and max values of terrain
    for n = 2 : 1 : length(terrainY)
        if terrainY(n) < yMin
            yMin = terrainY(n);
        elseif terrainY(n) > yMax
            yMax = terrainY(n);
        end
    end

    % Shift up terrain so no negative values
    desiredYmin = 100;
    yShift = desiredYmin - yMin;
    yUpperLim = yMax + 500 + yShift;

    terrainY = terrainY + yShift;

    % X offset, to remove odd lines when graphing 
    xOffset = intialXWidth / 100;
    hold on

    % Display terrain at this point if selected to see terrain generation
    if seeTerrain            
        plot(terrainX, terrainY)
        ylim([ 0 figHeight])
        xlim([ 0 figWidth])
        pause(delay)
    end
end