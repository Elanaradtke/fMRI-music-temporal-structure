%% ========================================================================
%% ANATOMISCHE ROI-ANALYSE: PAIRED SCATTERPLOT (CONTRAST 1: Music vs. Scrambled)
%% Peak 1: [62; -34; 24] (Right SMG) | Peak 2: [44; 0; 50] (Right PMC)
%% ========================================================================
clearvars; clc;

% --- 1. PFADE & KOORDINATE DEFINIEREN ---
base_first_level = '/hpc/workspace/2026-0458-MUSLOC/data/proc_elana/derivatives/spm_first_level_newfast';
subjects = {'sub-01', 'sub-02', 'sub-03', 'sub-04', 'sub-05', 'sub-06', ...
            'sub-07', 'sub-08', 'sub-09', 'sub-10', 'sub-11', 'sub-12'};

% -------------------------------------------------------------------------
% STELLSCHRAUBE 0: Zielkoordinate [X; Y; Z]
% Standard: Peak 1 [62; -34; 24] | Für Peak 2 auf [44; 0; 50] ändern
% -------------------------------------------------------------------------
target_voxel_mm  = [62; -34; 24]; 

% --- 2. ATLAS LADEN & ANATOMISCHE ROI DEFINIEREN ---
fprintf('1. Lade Neuromorphometrics Atlas...\n');
atlas_path = fullfile(spm('Dir'), 'tpm', 'labels_Neuromorphometrics.xml');
A = spm_atlas('load', atlas_path);

roi_label = spm_atlas('query', A, target_voxel_mm);
if iscell(roi_label)
    roi_label = roi_label{1};
end
fprintf('   -> Gefundene anatomische ROI: %s\n', roi_label);

fprintf('2. Erstelle NIfTI-Maske für die ROI...\n');
M = spm_atlas('mask', A, roi_label);
spm_write_vol(M, double(M.dat));
roi_mask_file = M.fname;

% --- 3. DATEN EXTRAHIEREN (BETA-GEWICHTE FUER ORIGINAL & SCRAMBLED) ---
fprintf('3. Extrahiere Beta-Gewichte pro Proband (Original & Scrambled)...\n');
n_sub = length(subjects);
beta_data = zeros(n_sub, 2); % Spalte 1: Original (beta_0001), Spalte 2: Scrambled (beta_0002)

for i = 1:n_sub
    sub_dir = fullfile(base_first_level, subjects{i});
    beta1_path = fullfile(sub_dir, 'beta_0001.nii'); % Original
    beta2_path = fullfile(sub_dir, 'beta_0002.nii'); % Scrambled
    
    if ~exist(beta1_path, 'file') || ~exist(beta2_path, 'file')
        error('Beta-Dateien nicht gefunden für %s unter: %s', subjects{i}, sub_dir);
    end

    beta_data(i, 1) = spm_summarise(beta1_path, roi_mask_file, @mean);
    beta_data(i, 2) = spm_summarise(beta2_path, roi_mask_file, @mean);
end

% =========================================================================
% PLOTTING & DARSTELLUNG (LAYOUT & ZOOM)
% =========================================================================

% -------------------------------------------------------------------------
% STELLSCHRAUBE 1: Deine angepasste Fenstergröße (Zeile 55)
% -------------------------------------------------------------------------
figure('Position', [100, 100, 600, 400], 'Color', 'w');

% -------------------------------------------------------------------------
% STELLSCHRAUBE 2: Ränder des Plots im Fenster [Links, Unten, Breite, Höhe]
% (Höhe auf 0.70 reduziert -> schafft mehr Platz oben für den Titel!) (Zeile 60)
% -------------------------------------------------------------------------
ax = axes('Position', [0.18, 0.12, 0.60, 0.70]);
hold on;

colors = lines(n_sub);

% 1. Probanden nach Y-Wert bei der 2. Bedingung sortieren
end_y_values = beta_data(:, 2);
[~, sort_idx] = sort(end_y_values);

% 2. ENT ZERRUNG DER TEXT-LABELS (Neu! Verhindert vertikales Überlappen) (Zeilen 69-77)
text_y = end_y_values(sort_idx);
y_range_raw = max(beta_data(:)) - min(beta_data(:));
min_spacing = y_range_raw * 0.045; % Mindestabstand: 4.5% der Gesamthöhe

for k = 2:n_sub
    if (text_y(k) - text_y(k-1)) < min_spacing
        text_y(k) = text_y(k-1) + min_spacing;
    end
end

% 3. Einzellinien & entzerrte Subjekt-Labels plotten
for rank = 1:n_sub
    i = sort_idx(rank);
    x_data = [1, 2];
    y_data = beta_data(i, :);
    
    plot(x_data, y_data, '-o', ...
        'Color', [colors(i, :) 0.45], ...
        'LineWidth', 1.2, ...
        'MarkerSize', 5.5, ...
        'MarkerFaceColor', colors(i, :), ...
        'MarkerEdgeColor', 'none');
        
    % Text an der entzerrten Y-Position platzieren
    text(2.04, text_y(rank), subjects{i}, ...
        'Color', colors(i, :) * 0.75, ...
        'FontSize', 8, ...
        'HorizontalAlignment', 'left', ...
        'VerticalAlignment', 'middle', ...
        'Interpreter', 'none', ...
        'Clipping', 'off');
end

% 4. Gruppen-Mittelwertslinie (Dicke schwarze Linie)
mean_data = mean(beta_data, 1);
plot([1, 2], mean_data, '-o', ...
    'Color', [0.1 0.1 0.1], ...
    'LineWidth', 2.8, ...
    'MarkerSize', 8, ...
    'MarkerFaceColor', [0.1 0.1 0.1]);

% -------------------------------------------------------------------------
% STELLSCHRAUBE 3: X-Achsen-Zoom (Links & Rechts schneiden)
% -------------------------------------------------------------------------
xlim([0.82, 2.24]);
xticks([1, 2]);
xticklabels({'Original', 'Scrambled'});

% -------------------------------------------------------------------------
% STELLSCHRAUBE 4: Y-Achsen-Zoom (Berücksichtigt auch die entzerrten Labels)
% -------------------------------------------------------------------------
y_min = min([beta_data(:); text_y]);
y_max = max([beta_data(:); text_y]);
y_range = y_max - y_min;
puffer = 0.08;
ylim([y_min - puffer * y_range, y_max + puffer * y_range]);

% Achsen & Beschriftung
ylabel('Mean ROI Beta Weight (a.u.)', 'FontSize', 11);
set(ax, 'FontSize', 10, 'TickDir', 'out', 'Box', 'off');

% Titel
display_title = sprintf('Anatomical ROI: Right SMG supramarginal gyrus\n(Peak MNI: [%d, %d, %d])', target_voxel_mm);
% display_title = sprintf('Anatomical ROI: Right Premotor Cortex (PMC)\n(Peak MNI: [%d, %d, %d])', target_voxel_mm);
title(display_title, 'FontSize', 10.5, 'FontWeight', 'normal');

grid on;
ax.GridAlpha = 0.15;
ax.LineWidth = 0.8;
hold off;

% --- EXPORT FIGURE ---
pdf_filename = sprintf('scatterplot_contrast1_%d_%d_%d_roi.pdf', target_voxel_mm(1), target_voxel_mm(2), target_voxel_mm(3));
png_filename = sprintf('scatterplot_contrast1_%d_%d_%d_roi.png', target_voxel_mm(1), target_voxel_mm(2), target_voxel_mm(3));

print(gcf, pdf_filename, '-dpdf', '-painters');
print(gcf, png_filename, '-dpng', '-r600');

fprintf('\nERFOLG: Scatterplot gespeichert unter:\n  -> %s\n  -> %s\n', pdf_filename, png_filename);