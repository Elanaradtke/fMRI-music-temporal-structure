%% ========================================================================
%% ANATOMISCHE ROI-ANALYSE: PAIRED SCATTERPLOT (CONTRAST 2: Music vs. Noise)
%% Peak 1 (Left STG): [-50; 2; -6]  |  Peak 2 (Right STG): [54; 10; -8]
%% ========================================================================
clearvars; clc;

% --- 1. PFADE & KOORDINATE DEFINIEREN ---
base_first_level = '/hpc/workspace/2026-0458-MUSLOC/data/proc_elana/derivatives/spm_first_level_newfast';
subjects = {'sub-01', 'sub-02', 'sub-03', 'sub-04', 'sub-05', 'sub-06', ...
            'sub-07', 'sub-08', 'sub-09', 'sub-10', 'sub-11', 'sub-12'};

% -------------------------------------------------------------------------
% STELLSCHRAUBE 0: Zielkoordinate [X; Y; Z]
% Peak 1 (Left STG):  target_voxel_mm = [-50; 2; -6];
% Peak 2 (Right STG): target_voxel_mm = [54; 10; -8];
% -------------------------------------------------------------------------
target_voxel_mm  = [54; 10; -8]; 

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

% --- 3. DATEN EXTRAHIEREN (BETA-GEWICHTE FUER ORIGINAL & NOISE) ---
fprintf('3. Extrahiere Beta-Gewichte pro Proband (Original & Noise)...\n');
n_sub = length(subjects);
beta_data = zeros(n_sub, 2); % Spalte 1: Original (beta_0001), Spalte 2: Noise (beta_0003)

for i = 1:n_sub
    sub_dir = fullfile(base_first_level, subjects{i});
    beta1_path = fullfile(sub_dir, 'beta_0001.nii'); % Original
    beta3_path = fullfile(sub_dir, 'beta_0003.nii'); % Noise
    
    if ~exist(beta1_path, 'file') || ~exist(beta3_path, 'file')
        error('Beta-Dateien nicht gefunden für %s unter: %s', subjects{i}, sub_dir);
    end

    beta_data(i, 1) = spm_summarise(beta1_path, roi_mask_file, @mean);
    beta_data(i, 2) = spm_summarise(beta3_path, roi_mask_file, @mean);
end

% =========================================================================
% PLOTTING & DARSTELLUNG (SAUBERES KONTRAST-1 LAYOUT)
% =========================================================================

figure('Position', [100, 100, 600, 400], 'Color', 'w');
ax = axes('Position', [0.18, 0.12, 0.60, 0.70]);
hold on;

colors = lines(n_sub);

% 1. Probanden nach Y-Wert bei Noise sortieren
end_y_values = beta_data(:, 2);
[~, sort_idx] = sort(end_y_values);

% 2. Entzerrung der Text-Labels (verhindert Überlappen)
text_y = end_y_values(sort_idx);
y_range_raw = max(beta_data(:)) - min(beta_data(:));
min_spacing = y_range_raw * 0.045;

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

% --- X-ACHSE & TICKS (KORRIGIERT) ---
xlim([0.82, 2.24]);
xticks([1, 2]);
xticklabels({'Original', 'Noise'});
xtickangle(0); % Waagerechte Schrift

% --- Y-ACHSE & ZOOM ---
y_min = min([beta_data(:); text_y]);
y_max = max([beta_data(:); text_y]);
y_range = y_max - y_min;
puffer = 0.08;
ylim([y_min - puffer * y_range, y_max + puffer * y_range]);

ylabel('Mean ROI Beta Weight (a.u.)', 'FontSize', 11);
set(ax, 'FontSize', 10, 'TickDir', 'out', 'Box', 'off');

% --- TITEL ---
% display_title = sprintf('Anatomical ROI: Left Superior Temporal Gyrus (STG)\n(Peak MNI: [%d, %d, %d])', target_voxel_mm);
display_title = sprintf('Anatomical ROI: Right Superior Temporal Gyrus (STG)\n(Peak MNI: [%d, %d, %d])', target_voxel_mm);
title(display_title, 'FontSize', 10.5, 'FontWeight', 'normal');

grid on;
ax.GridAlpha = 0.15;
ax.LineWidth = 0.8;
hold off;

% --- EXPORT FIGURE ---
pdf_filename = sprintf('scatterplot_contrast2_%d_%d_%d_roi.pdf', target_voxel_mm(1), target_voxel_mm(2), target_voxel_mm(3));
png_filename = sprintf('scatterplot_contrast2_%d_%d_%d_roi.png', target_voxel_mm(1), target_voxel_mm(2), target_voxel_mm(3));

print(gcf, pdf_filename, '-dpdf', '-painters');
print(gcf, png_filename, '-dpng', '-r600');

fprintf('\nERFOLG: Scatterplot gespeichert unter:\n  -> %s\n  -> %s\n', pdf_filename, png_filename);