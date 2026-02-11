function cmap = comsol_cmap(filename, M)
% COMSOLCONTINUOUSCOLORMAP  Read a COMSOL “Continuous” color file (3- or 4-column, or mixed)
%
%   CMAP = COMSOLCONTINUOUSCOLORMAP(FILENAME)
%       Reads the text file FILENAME (skipping any leading “%” comment lines).  
%       Each non-comment line may have either:
%         • 3 numbers:  R  G  B    (implicit weight = 1, except on the last line)
%         • 4 numbers:  R  G  B  W (explicit weight W).
%
%       The “weight” W(i) indicates how large the interval is between color i and color i+1.
%       We collect all weights (defaulting to 1 for any 3-column line except the last),
%       form a cumulative sum, normalize so that pos(1)=0 and pos(N)=1, and then
%       interpolate to produce a final M×3 colormap.  If M ≤ 1, this function
%       simply returns the raw N×3 RGB table (no interpolation).
%
%   CMAP = COMSOLCONTINUOUSCOLORMAP(FILENAME, M)
%       Same as above, but forces the output to be exactly M rows (M×3).  
%       If you call with M=0 or M=1, you get the raw N×3 table returned exactly
%       as read (no interpolation).
%
%   Example:
%       % (1) Read/ interpolate to 256 colors:
%       cmap256 = comsolContinuousColormap('HeatCamera.txt', 256);
%
%       % (2) Plot your data and use the colormap:
%       surf(X, Y, Z, T);  % whatever your FEM data is
%       shading interp;
%       colormap(cmap256);
%       caxis([-20, -3]);  % if you want to clip color-limits exactly as COMSOL did
%       colorbar;
%
%   Notes:
%     • Any line beginning with “%” is skipped.
%     • Blank lines are skipped.
%     • If any line has exactly 4 numeric tokens, that 4th token is taken as “W(i)”.
%       If a line has only 3 tokens, we take W(i)=1 for that line (unless it’s the last line, whose weight is ignored).
%     • Positions pos(i) are computed via cumulative sums of W(1:(N–1)), then normalized by pos(end).
%     • If you want the raw breakpoints without interpolation, call with M≤1.
%     • Make sure your last line has at least 3 tokens; its weight (if missing) is ignored.
%
%   See also INTERP1, COLORMAP, CAXIS.

    if nargin < 2
        M = 256;
    end

    %-------------------------------
    % 1) Read the file, skip “%” lines
    %-------------------------------
    fid = fopen(filename, 'r');
    if fid < 0
        error('Cannot open file "%s".', filename);
    end

    rawLines = {};
    while ~feof(fid)
        tline = strtrim(fgetl(fid));
        if isempty(tline)
            continue;            % skip blank lines
        end
        if tline(1) == '%'
            continue;            % skip comment lines
        end
        rawLines{end+1} = tline;  %#ok<AGROW>
    end
    fclose(fid);

    N = numel(rawLines);
    if N == 0
        error('No data lines found in "%s".', filename);
    end

    % Pre‐allocate arrays to hold R,G,B and W:
    R = zeros(N,1);
    G = zeros(N,1);
    B = zeros(N,1);
    W = ones(N,1);    % default weight = 1 for every line; last line’s weight will be ignored

    %-------------------------------
    % 2) Parse each line: count tokens
    %-------------------------------
    for i = 1:N
        vals = str2num(rawLines{i});  %#ok<ST2NM>
        nTokens = numel(vals);
        if nTokens == 3
            % %{R, G, B} only, so weight stays at default = 1
            R(i) = vals(1);
            G(i) = vals(2);
            B(i) = vals(3);
            % W(i) remains 1 (except if i==N, but we ignore W(N) anyway)
        elseif nTokens == 4
            % {R, G, B, W}
            R(i) = vals(1);
            G(i) = vals(2);
            B(i) = vals(3);
            W(i) = vals(4);
        else
            error('Line %d in "%s" has %d numeric values; expected 3 or 4.', i, filename, nTokens);
        end
    end

    %-------------------------------
    % 3) Build normalized positions “pos” from weights
    %-------------------------------
    % The last line’s weight W(N) is never used, so consider only W(1..N-1):
    if N > 1
        rawIntervals = W(1:(N-1));          % length = N–1
        cumI = [0; cumsum(rawIntervals)];    % length = N  (pos(1)=0)
        pos = cumI / cumI(end);              % normalize so pos(end)==1
    else
        % If N=1 (single color), then pos=0.
        pos = 0;
    end

    % Build the raw N×3 table of RGB breakpoints:
    RGB_breakpoints = [R, G, B];    % size N×3

    %-------------------------------
    % 4) If M <= 1, return raw breakpoints
    %-------------------------------
    if M <= 1
        % Just return the raw N×3 table (no interpolation)
        cmap = RGB_breakpoints;
        return;
    end

    %-------------------------------
    % 5) Otherwise, interpolate to exactly M rows
    %-------------------------------
    xi = linspace(0, 1, M).';  % M×1 equally‐spaced positions in [0,1]
    r_i = interp1(pos, R, xi, 'linear');
    g_i = interp1(pos, G, xi, 'linear');
    b_i = interp1(pos, B, xi, 'linear');

    cmap = [r_i, g_i, b_i];   % M×3
end
