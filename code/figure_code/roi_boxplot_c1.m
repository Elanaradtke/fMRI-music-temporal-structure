%% ========================================================================
%% ANATOMISCHE ROI-ANALYSE (CONTRAST 1: Music > Scrambled)
%% ========================================================================
clearvars; clc;

% --- 1. PFADE & KOORDINATE DEFINIEREN ---
second_level_dir = '/hpc/workspace/2026-0458-MUSLOC/data/proc_elana/derivatives/spm_second_level_newfast/contrast_01_music_vs_scrambled';
spm_mat_path     = fullfile(second_level_dir, 'SPM.mat');

% -------------------------------------------------------------------------
% STELLSCHRAUBE 0: Zielkoordinate [X; Y; Z]
% -------------------------------------------------------------------------
target_voxel_mm  = [44; 0; 50]; 

if ~exist(spm_mat_path, 'file')
    error('SPM.mat nicht gefunden unter: %s', spm_mat_path);
end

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

% --- 3. DATEN EXTRAHIEREN (SPM_SUMMARISE UEBER DIE GESAMTE ROI) ---
fprintf('3. Extrahiere Mittelwerte pro Proband aus der ROI...\n');
load(spm_mat_path);

n_sub          = length(SPM.xY.VY);
con_values     = zeros(n_sub, 1);
subject_labels = cell(n_sub, 1);

for i = 1:n_sub
    con_path = SPM.xY.VY(i).fname;
    if ~exist(con_path, 'file')
        error('First-Level Datei nicht gefunden: %s', con_path);
    end

    con_values(i) = spm_summarise(con_path, roi_mask_file, @mean);

    [~, sub_name] = fileparts(fileparts(con_path));
    if startsWith(sub_name, 'sub-')
        subject_labels{i} = sub_name;
    else
        subject_labels{i} = sprintf('sub-%02d', i);
    end
end

% --- 4. STATISTIK: OUTLIER-ERKENNUNG (1.5 * IQR) ---
Q1          = quantile(con_values, 0.25);
Q3          = quantile(con_values, 0.75);
IQR_val     = Q3 - Q1;
outlier_idx = (con_values < (Q1 - 1.5 * IQR_val)) | (con_values > (Q3 + 1.5 * IQR_val));

% =========================================================================
% PLOTTING & DARSTELLUNG (LAYOUT & ZOOM)
% =========================================================================

% -------------------------------------------------------------------------
% STELLSCHRAUBE 1: Fenstergröße [X-Pos, Y-Pos, Breite_px, Höhe_px]
% -------------------------------------------------------------------------
figure('Position', [100, 100, 440, 560], 'Color', 'w');

% -------------------------------------------------------------------------
% STELLSCHRAUBE 2: Ränder des Plots im Fenster [Links, Unten, Breite, Höhe] (in %)
% -------------------------------------------------------------------------
ax = axes('Position', [0.22, 0.12, 0.58, 0.76]);
hold on;

colors = lines(n_sub);

% Boxplot zeichnen
h_box   = boxplot(con_values, 'Widths', 0.22, 'Symbol', '');
h_boxes = findobj(gca, 'Tag', 'Box');
h_whisk = findobj(gca, 'Tag', 'Whisker');
h_caps  = findobj(gca, 'Tag', 'Cap');
h_med   = findobj(gca, 'Tag', 'Median');

set(h_boxes, 'Color', [0.4 0.4 0.4], 'LineWidth', 1.0);
set(h_whisk, 'Color', [0.6 0.6 0.6], 'LineStyle', '--', 'LineWidth', 0.8);
set(h_caps,  'Color', [0.6 0.6 0.6], 'LineWidth', 0.8);
set(h_med,   'Color', [0.1 0.1 0.1], 'LineWidth', 1.2);

% Jitter & Sortierung der Datenpunkte
rng(42);
jitter = (rand(n_sub, 1) - 0.5) * 0.14;
[~, sort_order] = sort(con_values);

for rank = 1:n_sub
    i = sort_order(rank);
    x_pos = 1 + jitter(i);
    y_pos = con_values(i);
    
    if mod(rank, 2) == 0
        x_offset = 0.035;
        h_align  = 'left';
    else
        x_offset = -0.035;
        h_align  = 'right';
    end

    if outlier_idx(i)
        plot(x_pos, y_pos, 'o', ...
            'MarkerSize', 5.5, ...
            'MarkerFaceColor', colors(i, :), ...
            'MarkerEdgeColor', [0.85 0.2 0.2], ...
            'LineWidth', 1.2);
            
        text(x_pos + x_offset, y_pos, sprintf('%s*', subject_labels{i}), ...
            'Color', [0.8 0.15 0.15], ...
            'FontSize', 8, ...
            'HorizontalAlignment', h_align, ...
            'Interpreter', 'none', ...
            'Clipping', 'off');
    else
        plot(x_pos, y_pos, 'o', ...
            'MarkerSize', 5, ...
            'MarkerFaceColor', colors(i, :), ...
            'MarkerEdgeColor', 'none');
            
        text(x_pos + x_offset, y_pos, subject_labels{i}, ...
            'Color', colors(i, :) * 0.7, ...
            'FontSize', 8, ...
            'HorizontalAlignment', h_align, ...
            'Interpreter', 'none', ...
            'Clipping', 'off');
    end
end

% -------------------------------------------------------------------------
% STELLSCHRAUBE 3: X-Achsen-Zoom (Links & Rechts schneiden)
% -------------------------------------------------------------------------
xlim([0.72, 1.28]); % Je enger an 1 (z.B. [0.75, 1.25]), desto enger der Plot

% -------------------------------------------------------------------------
% STELLSCHRAUBE 4: Y-Achsen-Zoom (Oben & Unten automatisch schneiden)
% -------------------------------------------------------------------------
y_min = min(con_values);
y_max = max(con_values);
y_range = y_max - y_min;
puffer = 0.08; % 8% Abstand oben und unten zu den extremsten Punkten
ylim([y_min - puffer * y_range, y_max + puffer * y_range]);

% Achsen-Formatierung
ylabel('Mean ROI Contrast Weight (a.u.)', 'FontSize', 11);
set(ax, 'XTick', 1, 'XTickLabel', {'Music > Scrambled'}, ...
    'FontSize', 10, 'TickDir', 'out', 'Box', 'off');

% Titel
% display_title = sprintf('Anatomical ROI: Right SMG supramarginal gyrus\n(Peak MNI: [%d, %d, %d])', target_voxel_mm);
display_title = sprintf('Anatomical ROI: Right Premotor Cortex (PMC)\n(Peak MNI: [%d, %d, %d])', target_voxel_mm);
title(display_title, 'FontSize', 10.5, 'FontWeight', 'normal');


grid on;
ax.GridAlpha = 0.15;
ax.LineWidth = 0.8;
hold off;

% --- EXPORT FIGURE ---
pdf_filename = sprintf('boxplot_contrast1_%d_%d_%d_roi.pdf', target_voxel_mm(1), target_voxel_mm(2), target_voxel_mm(3));
png_filename = sprintf('boxplot_contrast1_%d_%d_%d_roi.png', target_voxel_mm(1), target_voxel_mm(2), target_voxel_mm(3));

print(gcf, pdf_filename, '-dpdf', '-painters');
print(gcf, png_filename, '-dpng', '-r600');

fprintf('\nERFOLG: Grafik gespeichert unter:\n  -> %s\n  -> %s\n', pdf_filename, png_filename);