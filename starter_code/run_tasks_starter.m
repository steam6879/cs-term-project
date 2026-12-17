%% EEC3610 제어시스템설계 텀 프로젝트 — Task 2~7 검증 스크립트
% 이 스크립트에는 함수 구현이 없음. 함수는 task2_identification.m ~
% task7_testbed.m의 TODO 블록에서 구현하고, 설계 결정(후보 극점·영점, rho,
% 추정기 배수)은 my_design_choices.m에 입력함. 이 스크립트는 그 함수들을
% 불러 검증 값을 출력함.
%
% * 절(section)마다 Ctrl+Enter로 실행함.
% * 라이브 스크립트로 보려면 편집기 탭에서 이 파일을 우클릭하고
%   "Open as Live Script"를 선택함.
% * 함수 파일을 수정·저장하면 MATLAB이 자동으로 다시 읽으므로 재시작이 필요 없음.
% * Task 3 이후는 my_design_choices.m에서 선택한 Task 2 모델을 사용함.

clear; close all;

%% Task 2 — 전달함수와 SSM 구성
% 측정 주파수응답에서 2·4·6차 후보 전달함수를 만들어 오차를 비교하고, 선택한 전달함수를 시계열 기록으로 검증함.
% 함수 설명: help task2_identification

%% Task 2(a) — 측정 주파수응답 불러오기
cfg = project_config();
frf = load(fullfile(cfg.data_dir, 'id_frf.mat'));
rec_val = load(fullfile(cfg.data_dir, 'validation_time.mat'));
fprintf('[Task 2(a)] FRF 측정점 %d개, %.2f ~ %.2f Hz, 입력 진폭 %.2f\n', ...
    numel(frf.w_rad_s), frf.w_rad_s(1)/(2*pi), frf.w_rad_s(end)/(2*pi), frf.input_amplitude);
choices = my_design_choices();

%% Task 2(b) — 후보 전달함수
[G_sel, Gs] = task2_identification.candidate_tfs(choices);
for k = 1:numel(Gs)
    fprintf('[Task 2(b)] %-8s 차수 %d, 저주파 이득 %.4f mV/mA\n', ...
        choices.candidates(k).name, order(Gs{k}), dcgain(Gs{k}));
end

%% Task 2(c) — 측정 FRF와 비교, 차수 선택
fprintf('[Task 2(c)] %-8s %6s %16s\n', 'name', 'order', 'FRF rel. error');
for k = 1:numel(Gs)
    e = task2_identification.evaluate_frf(Gs{k}, frf);
    fprintf('[Task 2(c)] %-8s %6d %16.4f\n', choices.candidates(k).name, ...
        order(Gs{k}), e.rel_error);
end
assert(~isempty(G_sel), 'Task2:Choices', ...
    'my_design_choices.m의 TODO [Task 2(c)]를 채우십시오.');
fprintf('[Task 2(c)] 선택 차수 %d\n', choices.selected_order);

%% Task 2(d) — 선택 모델의 시간 영역 검증
fv = task2_identification.validate_time(G_sel, rec_val);
fprintf('[Task 2(d)] fit(validation_time) %.2f %%\n', fv.fit_percent);

%% Task 3 — Controllability와 Observability
% Task 2에서 선택한 전달함수를 modal form SSM으로 바꾸고, 극점·영점, controllability·observability 행렬의 determinant, 근접 상쇄 시험을 계산함.
% 함수 설명: help task3_structure

%% Task 3(a) — SSM과 전달함수 일치 확인
cfg = project_config();
choices = my_design_choices();
G_sel = task2_identification.candidate_tfs(choices);
model = task3_structure.realize_state_space(G_sel);
w = logspace(0, 3, 50);
H_ss = squeeze(freqresp(ss(model.A, model.B, model.C, model.D), w));
H_tf = squeeze(freqresp(G_sel, w));
fprintf('[Task 3(a)] n = %d | SSM과 전달함수의 주파수응답 상대오차 %.2e\n', ...
    size(model.A, 1), norm(H_ss - H_tf)/norm(H_tf));

%% Task 3(b) — 개루프 극점과 영점
modes = task3_structure.compute_modes(model);
fprintf('[Task 3(b)] 극점, det(sI - A) = 0:\n'); disp(modes.poles.');
fprintf('[Task 3(b)] 영점:\n'); disp(modes.zeros.');
fprintf('[Task 3(b)] 가장 가까운 극점–영점 쌍 %s / %s, 상대 간격 %.4f\n', ...
    num2str(modes.nearest(1)), num2str(modes.nearest(2)), modes.min_gap);

%% Task 3(c) — controllability·observability 행렬의 determinant
r = task3_structure.compute_ctrb_obsv(model);
fprintf('[Task 3(c)] det(Wc) = %.4e | det(Wo) = %.4e\n', r.det_ctrb, r.det_obsv);

%% Task 3(d) — 극점–영점 근접 상쇄 시험
c = choices.candidates(arrayfun(@(x) numel(x.poles), choices.candidates) == choices.selected_order);
if isempty(c(1).zeros)
    fprintf('[Task 3(d)] 선택한 모델에 영점이 없어 시험을 건너뜀.\n');
else
    disp(task3_structure.sweep_cancellation(c(1), cfg.cancellation_gaps));
end

%% Task 4 — LQR 설계
% rho에 따른 폐루프 극점, 출력 편차 에너지, 자극 에너지를 비교하고 rho를 선택함.
% 함수 설명: help task4_lqr

%% Task 4(a) — rho별 LQR 이득
cfg = project_config();
choices = my_design_choices();
model = task3_structure.realize_state_space(task2_identification.candidate_tfs(choices));
assert(numel(choices.rho_grid) >= 5, 'Task4:Choices', ...
    'my_design_choices.m의 TODO [Task 4(a)]를 채우십시오.');
assert(all(choices.rho_grid >= cfg.rho_range(1) & choices.rho_grid <= cfg.rho_range(2)), ...
    'Task4:Choices', 'rho_grid는 cfg.rho_range 범위 안에 있어야 함.');
for rho = choices.rho_grid
    K = task4_lqr.design_lqr(model, rho);
    fprintf('[Task 4(a)] rho = %-10.4g ||K|| = %.4g\n', rho, norm(K));
end

%% Task 4(b) — rho에 따른 폐루프 극점 이동
poles = zeros(size(model.A, 1), numel(choices.rho_grid));
for k = 1:numel(choices.rho_grid)
    [~, poles(:, k)] = task4_lqr.design_lqr(model, choices.rho_grid(k));
end
fprintf('[Task 4(b)] 폐루프 극점 (열 = rho):\n'); disp(poles);

%% Task 4(c) — 시험 외란 펄스 응답의 성능 비교
summary = task4_lqr.sweep_rho(model, choices.rho_grid, cfg.lqr_test, cfg.u_max);
fprintf('[Task 4(c)] rho별 성능 비교:\n'); disp(summary);

%% Task 4(d) — 선택한 rho
assert(isfinite(choices.rho), 'Task4:Choices', ...
    'my_design_choices.m의 TODO [Task 4(d)]를 채우십시오.');
assert(choices.rho >= cfg.rho_range(1) && choices.rho <= cfg.rho_range(2), 'Task4:Choices', ...
    'rho는 cfg.rho_range 범위 안에 있어야 함.');
[K, p] = task4_lqr.design_lqr(model, choices.rho);
r = task4_lqr.simulate_state_feedback(model, K, cfg.lqr_test);
fprintf('[Task 4(d)] rho = %g | 가장 느린 극점 실수부 %.2f | peak |u| %.3f | E_u %.4f\n', ...
    choices.rho, max(real(p)), r.peak_u, r.E_u);

%% Task 5 — Full-state estimator 설계
% 감쇠율 배수별 추정기를 설계하고 초기 오차 수렴과 측정 잡음의 영향을 비교함.
% 함수 설명: help task5_estimator

%% Task 5(a) — 선택한 rho의 제어기 극점과 배수별 추정기 목표 극점
cfg = project_config();
choices = my_design_choices();
model = task3_structure.realize_state_space(task2_identification.candidate_tfs(choices));
assert(isfinite(choices.rho), 'Task5:Choices', ...
    'my_design_choices.m의 TODO [Task 4(d)]를 먼저 채우십시오.');
[K, pc] = task4_lqr.design_lqr(model, choices.rho);
fprintf('[Task 5(a)] 제어기 극점 (rho = %g):\n', choices.rho); disp(pc.');
for factor = cfg.estimator.factors
    fprintf('[Task 5(a)] 배수 %g 목표 극점:\n', factor);
    disp(task5_estimator.scale_observer_poles(pc, factor).');
end

%% Task 5(b)-(c) — 배수별 추정기 이득, 초기 오차 수렴과 잡음 영향 비교
fprintf('[Task 5(b,c)] %6s %10s %12s %12s %14s %10s\n', 'factor', '||L||', ...
    'assign err', 't_1pct [s]', 'noisy tail rms', 'du rms');
for factor = cfg.estimator.factors
    pe = task5_estimator.scale_observer_poles(pc, factor);
    d = task5_estimator.design_estimator(model, pe);
    s = task5_estimator.simulate_estimation_error(model, K, d.L, cfg.estimator, cfg.sample_time);
    fprintf('[Task 5(b,c)] %6g %10.4g %12.2e %12.3f %14.4g %10.4g\n', factor, norm(d.L), ...
        d.assignment_error, s.t_1pct, s.noisy_tail_rms, s.du_rms);
end
assert(isfinite(choices.observer_factor), 'Task5:Choices', ...
    'my_design_choices.m의 TODO [Task 5(c)]를 채우십시오.');
fprintf('[Task 5(c)] 선택한 감쇠율 배수 %g\n', choices.observer_factor);

%% Task 6 — 제어기와 추정기의 결합 및 폐루프 검증
% 결합 시스템 극점과 네 가지 상황의 응답을 확인함.
% 함수 설명: help task6_closed_loop

%% Task 6(a) — 결합 시스템 극점 확인
cfg = project_config();
choices = my_design_choices();
model = task3_structure.realize_state_space(task2_identification.candidate_tfs(choices));
[K, pc] = task4_lqr.design_lqr(model, choices.rho);
est = task5_estimator.design_estimator(model, ...
    task5_estimator.scale_observer_poles(pc, choices.observer_factor));
L = est.L;
aug = task6_closed_loop.build_augmented_matrix(model, K, L);
fprintf('[Task 6(a)] 극점 일치 오차 %.2e | 최대 실수부 %.3f | 안정 %d\n', ...
    aug.match_error, max(real(aug.poles)), aug.stable);

%% Task 6(b) — 네 가지 상황의 응답
for sc = cfg.closed_loop.scenarios
    r = task6_closed_loop.simulate_output_feedback(model, K, L, sc, cfg);
    fprintf('[Task 6(b)] %-12s E_y %.4g | E_u %.4g | peak |u| %6.2f | 포화 비율 %.3f | 최종 추정 오차 %.2e\n', ...
        sc.name, r.E_y, r.E_u, r.peak_u, r.sat_fraction, r.est_error(end));
end

%% Task 7 — 환자 이식 준비
% 이식 전 조건을 점검하고 환자에게 이식할 제어기 파일(controller_submission.mat)을 만듦.
% 함수 설명: help task7_testbed

%% Task 7 — 이식 전 조건 점검, 제출 파일 작성, 제어기 스펙 시트
cfg = project_config();
choices = my_design_choices();
identified = task3_structure.realize_state_space(task2_identification.candidate_tfs(choices));
model = identified;
[K, pc] = task4_lqr.design_lqr(model, choices.rho);
pe = task5_estimator.scale_observer_poles(pc, choices.observer_factor);
est = task5_estimator.design_estimator(model, pe);
m = struct('A', model.A, 'B', model.B, 'C', model.C, 'D', model.D);
[ok, messages] = task7_testbed.check_submission(m, identified, K, est.L, choices.rho, pe);
G = tf(ss(model.A, model.B, model.C, model.D));
fprintf('\n===== 제어기 스펙 시트 (closed-loop neuromodulation) =====\n');
fprintf('설계 모델      : %d차 SSM, 저주파 이득 %.4f mV/mA\n', size(model.A, 1), dcgain(G));
fprintf('상태 피드백    : LQR, rho = %g, ||K|| = %.4g\n', choices.rho, norm(K));
fprintf('  제어기 극점  : %s\n', num2str(pc.', '%.4g  '));
fprintf('추정기         : 감쇠율 배수 %g, ||L|| = %.4g, 배치 오차 %.2e\n', ...
    choices.observer_factor, norm(est.L), est.assignment_error);
fprintf('  추정기 극점  : %s\n', num2str(pe.', '%.4g  '));
fprintf('자극 한계      : |u| <= %g mA\n', cfg.u_max);
fprintf('이식 전 점검   : %s\n', string(ok));
for k = 1:numel(messages), fprintf('  - %s\n', messages{k}); end
if ok
    file = fullfile(fileparts(which('project_config')), 'controller_submission.mat');
    write_submission(file, m, identified, K, est.L, choices.rho, pe);
    fprintf('제출 파일      : %s\n', file);
end
fprintf('==========================================================\n');

%% 보고서용 그림
% 이 절부터 보고서에 필요한 그림을 자유롭게 작성함. 예:
%   측정 FRF와 후보 모델의 Bode 선도, 검증 기록과 lsim 예측,
%   rho별 극점 이동과 출력–자극 트레이드오프, 추정기 배수별 오차·잡음 비교,
%   근접 상쇄 시험(modal·전치 SSM)의 이득·det 그래프, 상황별 y(t)·u(t).

%% 보고서용 그림 — Task 2(a)~(d)
cfg = project_config();
choices = my_design_choices();
frf = load(fullfile(cfg.data_dir, 'id_frf.mat'));
rec_val = load(fullfile(cfg.data_dir, 'validation_time.mat'));
[G_sel, Gs] = task2_identification.candidate_tfs(choices);
fig_dir = fullfile(fileparts(which('project_config')), 'figures');
if ~exist(fig_dir, 'dir'), mkdir(fig_dir); end

% Task 2(a): 측정 FRF Bode plot
figure('Name', 'Task 2(a) measured FRF');
try, theme(gcf, 'light'); catch, end   % 다크 모드에서도 흰 배경으로 저장 (R2025a+)
subplot(2,1,1); semilogx(frf.w_rad_s, 20*log10(frf.mag_ratio), 'ko-', 'MarkerFaceColor', 'k');
grid on; ylabel('Magnitude [dB]'); title('Measured frequency response (id\_frf.mat)');
subplot(2,1,2); semilogx(frf.w_rad_s, frf.phase_deg, 'ko-', 'MarkerFaceColor', 'k');
grid on; ylabel('Phase [deg]'); xlabel('\omega [rad/s]');
print(gcf, fullfile(fig_dir, 'task2a_bode_measured.png'), '-dpng', '-r150');

% Task 2(b),(c): 후보 모델과 측정 FRF 비교 (측정 대역 밖까지 연장)
w_fine = logspace(log10(2), log10(1000), 400).';
styles = {'b--', 'g-.', 'r-'};
figure('Name', 'Task 2(c) candidate comparison');
try, theme(gcf, 'light'); catch, end   % 다크 모드에서도 흰 배경으로 저장 (R2025a+)
for k = 1:numel(Gs)
    Hk = squeeze(freqresp(Gs{k}, w_fine));
    ek = task2_identification.evaluate_frf(Gs{k}, frf);
    lbl = sprintf('%s (e = %.4f)', choices.candidates(k).name, ek.rel_error);
    subplot(2,1,1); semilogx(w_fine, 20*log10(abs(Hk)), styles{k}, 'LineWidth', 1.2, 'DisplayName', lbl); hold on;
    subplot(2,1,2); semilogx(w_fine, unwrap(angle(Hk))*180/pi, styles{k}, 'LineWidth', 1.2, 'DisplayName', lbl); hold on;
end
subplot(2,1,1); semilogx(frf.w_rad_s, 20*log10(frf.mag_ratio), 'ko', 'MarkerFaceColor', 'k', 'DisplayName', 'measured');
grid on; ylabel('Magnitude [dB]'); legend('Location', 'southwest'); title('Candidate models vs. measured FRF');
subplot(2,1,2); semilogx(frf.w_rad_s, frf.phase_deg, 'ko', 'MarkerFaceColor', 'k', 'DisplayName', 'measured');
grid on; ylabel('Phase [deg]'); xlabel('\omega [rad/s]'); ylim([-270 10]);
print(gcf, fullfile(fig_dir, 'task2c_bode_candidates.png'), '-dpng', '-r150');

% Task 2(d): validation_time 기록과 선택 모델의 lsim 예측
fv = task2_identification.validate_time(G_sel, rec_val);
figure('Name', 'Task 2(d) time-domain validation');
try, theme(gcf, 'light'); catch, end   % 다크 모드에서도 흰 배경으로 저장 (R2025a+)
subplot(2,1,1); plot(rec_val.t, rec_val.u, 'k'); grid on; ylabel('u [mA]');
title(sprintf('Validation (%d-state model): fit = %.2f %%', choices.selected_order, fv.fit_percent));
subplot(2,1,2); plot(rec_val.t, rec_val.y, 'Color', [0.6 0.6 0.6]); hold on;
plot(rec_val.t, fv.y_pred, 'r', 'LineWidth', 1.2); grid on;
ylabel('y [mV]'); xlabel('t [s]'); legend('measured', 'model (lsim)', 'Location', 'southwest');
print(gcf, fullfile(fig_dir, 'task2d_validation.png'), '-dpng', '-r150');

%% 보고서용 그림 — Task 3(b), 3(d)
cfg = project_config();
choices = my_design_choices();
model = task3_structure.realize_state_space(task2_identification.candidate_tfs(choices));
modes = task3_structure.compute_modes(model);
fig_dir = fullfile(fileparts(which('project_config')), 'figures');
if ~exist(fig_dir, 'dir'), mkdir(fig_dir); end

% Task 3(b): 개루프 극점·영점 지도 (전체 + 원점 부근 확대)
figure('Name', 'Task 3(b) pole-zero map');
try, theme(gcf, 'light'); catch, end   % 다크 모드에서도 흰 배경으로 저장 (R2025a+)
for k = 1:2
    subplot(1,2,k);
    plot(real(modes.poles), imag(modes.poles), 'bx', 'MarkerSize', 10, 'LineWidth', 1.5); hold on;
    plot(real(modes.zeros), imag(modes.zeros), 'ro', 'MarkerSize', 8, 'LineWidth', 1.5);
    plot(real(modes.nearest), imag(modes.nearest), 'k:', 'LineWidth', 1);
    grid on; xlabel('Re(s) [rad/s]'); ylabel('Im(s) [rad/s]');
    if k == 1
        xlim([-850 50]); ylim([-150 150]); title('Open-loop poles (x) and zeros (o)');
        legend('poles', 'zeros', 'Location', 'northwest');
    else
        xlim([-60 5]); ylim([-30 30]);
        title(sprintf('Zoom: nearest pair, gap = %.3f', modes.min_gap));
    end
    plot([0 0], ylim, 'k-', 'HandleVisibility', 'off');   % 허수축 (범례 제외)
end
print(gcf, fullfile(fig_dir, 'task3b_pzmap.png'), '-dpng', '-r150');

% Task 3(d): 근접 상쇄 시험 — ||K||, ||L||, |det C|, |det O| vs. gap (modal vs. 전치 SSM)
c = choices.candidates(arrayfun(@(x) numel(x.poles), choices.candidates) == choices.selected_order);
S = task3_structure.sweep_cancellation(c(1), cfg.cancellation_gaps);
figure('Name', 'Task 3(d) near pole-zero cancellation');
try, theme(gcf, 'light'); catch, end   % 다크 모드에서도 흰 배경으로 저장 (R2025a+)
subplot(2,2,1); loglog(S.gap, S.K_norm, 'bo-', S.gap, S.K_norm_T, 'rs--'); grid on;
set(gca, 'XDir', 'reverse'); ylabel('||K||'); title('State-feedback gain'); legend('modal (A,B,C)', 'transpose (A'',C'',B'')');
subplot(2,2,2); loglog(S.gap, S.L_norm, 'bo-', S.gap, S.L_norm_T, 'rs--'); grid on;
set(gca, 'XDir', 'reverse'); ylabel('||L||'); title('Estimator gain');
subplot(2,2,3); loglog(S.gap, abs(S.det_ctrb), 'bo-', S.gap, abs(S.det_ctrb_T), 'rs--'); grid on;
set(gca, 'XDir', 'reverse'); ylabel('|det C|'); xlabel('relative gap |p - z|/|p|'); title('Controllability');
subplot(2,2,4); loglog(S.gap, abs(S.det_obsv), 'bo-', S.gap, abs(S.det_obsv_T), 'rs--'); grid on;
set(gca, 'XDir', 'reverse'); ylabel('|det O|'); xlabel('relative gap |p - z|/|p|'); title('Observability');
print(gcf, fullfile(fig_dir, 'task3d_cancellation_sweep.png'), '-dpng', '-r150');

%% 보고서용 그림 — Task 4(b), 4(c)
cfg = project_config();
choices = my_design_choices();
model = task3_structure.realize_state_space(task2_identification.candidate_tfs(choices));
modes = task3_structure.compute_modes(model);
fig_dir = fullfile(fileparts(which('project_config')), 'figures');
if ~exist(fig_dir, 'dir'), mkdir(fig_dir); end

% Task 4(b): SRL. 1 + rho*G(-s)G(s) = 0  <=>  D(s)D(-s) + rho*N(s)N(-s) = 0 의 좌반면 근
[num, den] = tfdata(tf(ss(model.A, model.B, model.C, model.D)), 'v');
num = num(find(abs(num) > 1e-12 * max(abs(num)), 1):end);     % 앞쪽 0 계수 제거
flip_s = @(p) p .* (-1).^(numel(p)-1:-1:0);                     % p(s) -> p(-s) 계수
DD = conv(den, flip_s(den));
NN = conv(num, flip_s(num));
NN = [zeros(1, numel(DD) - numel(NN)), NN];
rho_dense = logspace(-2, 8, 600);
srl = zeros(size(model.A, 1), numel(rho_dense));
for k = 1:numel(rho_dense)
    rr = roots(DD + rho_dense(k) * NN);
    rr = rr(real(rr) < 0);
    [~, o] = sort(abs(rr)); srl(:, k) = rr(o);
end
pc_grid = zeros(size(model.A, 1), numel(choices.rho_grid));
for k = 1:numel(choices.rho_grid)
    [~, pc_grid(:, k)] = task4_lqr.design_lqr(model, choices.rho_grid(k));
end
figure('Name', 'Task 4(b) closed-loop poles vs rho');
try, theme(gcf, 'light'); catch, end   % 다크 모드에서도 흰 배경으로 저장 (R2025a+)
for sp = 1:2
    subplot(1, 2, sp);
    plot(real(srl(:)), imag(srl(:)), '.', 'Color', [0.75 0.75 0.75], 'MarkerSize', 3); hold on;
    cmap = jet(numel(choices.rho_grid));
    for k = 1:numel(choices.rho_grid)
        plot(real(pc_grid(:, k)), imag(pc_grid(:, k)), 's', 'Color', cmap(k, :), ...
            'MarkerFaceColor', cmap(k, :), 'MarkerSize', 5);
    end
    plot(real(modes.poles), imag(modes.poles), 'kx', 'MarkerSize', 10, 'LineWidth', 1.5);
    plot(real(modes.zeros), imag(modes.zeros), 'ko', 'MarkerSize', 8, 'LineWidth', 1.5);
    grid on; xlabel('Re(s) [rad/s]'); ylabel('Im(s) [rad/s]');
    if sp == 1
        xlim([-900 50]); ylim([-500 500]);
        title('LQR poles vs \rho (blue: small, red: large)');
    else
        xlim([-60 5]); ylim([-30 30]); title('Zoom near the origin');
    end
end
print(gcf, fullfile(fig_dir, 'task4b_srl_poles.png'), '-dpng', '-r150');

% Task 4(c): rho별 트레이드오프와 시험 외란 응답
S = task4_lqr.sweep_rho(model, choices.rho_grid, cfg.lqr_test, cfg.u_max);
figure('Name', 'Task 4(c) trade-off');
try, theme(gcf, 'light'); catch, end   % 다크 모드에서도 흰 배경으로 저장 (R2025a+)
subplot(1,2,1);
semilogx(S.rho, S.E_y_ratio, 'bo-', 'LineWidth', 1.2); hold on;
semilogx(S.rho([1 end]), cfg.target_energy_ratio * [1 1], 'k--');
semilogx(choices.rho, interp1(S.rho, S.E_y_ratio, choices.rho), 'rp', 'MarkerSize', 14, 'MarkerFaceColor', 'r');
grid on; xlabel('\rho'); ylabel('E_y / E_y^{OL}'); title('Output-deviation energy ratio');
subplot(1,2,2);
loglog(S.rho, S.E_u, 'bo-', S.rho, S.peak_u, 'gs-', 'LineWidth', 1.2); grid on;
xlabel('\rho'); legend('E_u [mA^2 s]', 'peak |u| [mA]', 'Location', 'northwest');
title('Stimulation effort');
print(gcf, fullfile(fig_dir, 'task4c_tradeoff.png'), '-dpng', '-r150');

ol = task4_lqr.simulate_state_feedback(model, zeros(1, size(model.A, 1)), cfg.lqr_test);
figure('Name', 'Task 4(c) pulse response');
try, theme(gcf, 'light'); catch, end   % 다크 모드에서도 흰 배경으로 저장 (R2025a+)
show = [10 100 1000 10000];
subplot(2,1,1); plot(ol.t, ol.y, 'k', 'LineWidth', 1.2); hold on;
subplot(2,1,2); plot(ol.t, ol.u, 'k', 'LineWidth', 1.2); hold on;
lg = {'open loop (K = 0)'};
for rho = show
    K = task4_lqr.design_lqr(model, rho);
    r = task4_lqr.simulate_state_feedback(model, K, cfg.lqr_test);
    subplot(2,1,1); plot(r.t, r.y, 'LineWidth', 1.0);
    subplot(2,1,2); plot(r.t, r.u, 'LineWidth', 1.0);
    lg{end+1} = sprintf('\\rho = %g', rho);
end
subplot(2,1,1); grid on; ylabel('y [mV]'); legend(lg, 'Location', 'northeast');
title(sprintf('Test disturbance pulse %g mA, %.1f-%.1f s', cfg.lqr_test.amplitude, cfg.lqr_test.onset, cfg.lqr_test.offset));
subplot(2,1,2); grid on; ylabel('u [mA]'); xlabel('t [s]');
print(gcf, fullfile(fig_dir, 'task4c_pulse_response.png'), '-dpng', '-r150');

%% 보고서용 그림 — Task 5(a), 5(c)
cfg = project_config();
choices = my_design_choices();
model = task3_structure.realize_state_space(task2_identification.candidate_tfs(choices));
[K, pc] = task4_lqr.design_lqr(model, choices.rho);
fig_dir = fullfile(fileparts(which('project_config')), 'figures');
if ~exist(fig_dir, 'dir'), mkdir(fig_dir); end
factors = cfg.estimator.factors;
cols = {'b', 'g', 'r'};

% Task 5(a): 제어기 극점과 배수별 추정기 목표 극점
figure('Name', 'Task 5(a) observer target poles');
try, theme(gcf, 'light'); catch, end   % 다크 모드에서도 흰 배경으로 저장 (R2025a+)
plot(real(pc), imag(pc), 'kx', 'MarkerSize', 10, 'LineWidth', 1.5); hold on;
lg = {'controller poles'};
for k = 1:numel(factors)
    pe = task5_estimator.scale_observer_poles(pc, factors(k));
    plot(real(pe), imag(pe), [cols{k} 'o'], 'MarkerSize', 7, 'LineWidth', 1.2);
    lg{end+1} = sprintf('observer, factor %g', factors(k));
end
grid on; xlabel('Re(s) [rad/s]'); ylabel('Im(s) [rad/s]'); legend(lg, 'Location', 'northwest');
title(sprintf('Observer target poles (rho = %g)', choices.rho));
set(gca, 'XScale', 'linear'); xlim([-5000 100]);
print(gcf, fullfile(fig_dir, 'task5a_observer_poles.png'), '-dpng', '-r150');

% Task 5(c): 배수별 초기 오차 수렴, 잡음 포함 오차, 잡음성 자극 성분
figure('Name', 'Task 5(c) estimation error');
try, theme(gcf, 'light'); catch, end   % 다크 모드에서도 흰 배경으로 저장 (R2025a+)
lg = {};
for k = 1:numel(factors)
    pe = task5_estimator.scale_observer_poles(pc, factors(k));
    d = task5_estimator.design_estimator(model, pe);
    s = task5_estimator.simulate_estimation_error(model, K, d.L, cfg.estimator, cfg.sample_time);
    tag = sprintf('factor %g', factors(k));
    if ~d.reliable, tag = [tag ' (excluded)']; end
    lg{end+1} = tag;
    subplot(3,1,1); semilogy(s.t, max(s.err_clean, 1e-12), cols{k}, 'LineWidth', 1.2); hold on;
    subplot(3,1,2); semilogy(s.t, s.err_noisy, cols{k}, 'LineWidth', 1.0); hold on;
    subplot(3,1,3); plot(s.t, s.du_noise, cols{k}, 'LineWidth', 1.0); hold on;
end
subplot(3,1,1); grid on; ylabel('error norm (no noise)'); legend(lg, 'Location', 'northeast');
title('Estimation error: convergence and noise sensitivity'); ylim([1e-6 10]);
subplot(3,1,2); grid on; ylabel('error norm (with noise)');
subplot(3,1,3); grid on; ylabel('K*xerr from noise [mA]'); xlabel('t [s]');
print(gcf, fullfile(fig_dir, 'task5c_estimation_error.png'), '-dpng', '-r150');

%% 보고서용 그림 — Task 6(a), 6(b)
cfg = project_config();
choices = my_design_choices();
model = task3_structure.realize_state_space(task2_identification.candidate_tfs(choices));
[K, pc] = task4_lqr.design_lqr(model, choices.rho);
est = task5_estimator.design_estimator(model, task5_estimator.scale_observer_poles(pc, choices.observer_factor));
L = est.L;
n = size(model.A, 1);
fig_dir = fullfile(fileparts(which('project_config')), 'figures');
if ~exist(fig_dir, 'dir'), mkdir(fig_dir); end

% Task 6(a): 결합 시스템 극점과 제어기·추정기 극점의 합집합
aug = task6_closed_loop.build_augmented_matrix(model, K, L);
figure('Name', 'Task 6(a) augmented poles');
try, theme(gcf, 'light'); catch, end   % 다크 모드에서도 흰 배경으로 저장 (R2025a+)
plot(real(aug.poles), imag(aug.poles), 'ko', 'MarkerSize', 10, 'LineWidth', 1.2); hold on;
plot(real(eig(model.A - model.B*K)), imag(eig(model.A - model.B*K)), 'bx', 'MarkerSize', 9, 'LineWidth', 1.5);
plot(real(eig(model.A - L*model.C)), imag(eig(model.A - L*model.C)), 'r+', 'MarkerSize', 9, 'LineWidth', 1.5);
grid on; xlabel('Re(s) [rad/s]'); ylabel('Im(s) [rad/s]');
legend('eig(A_{aug})', 'eig(A - BK)', 'eig(A - LC)', 'Location', 'northwest');
title(sprintf('Separation principle: match error %.1e', aug.match_error));
print(gcf, fullfile(fig_dir, 'task6a_augmented_poles.png'), '-dpng', '-r150');

% Task 6(b): 네 가지 상황 (개루프 K = 0과 비교), 요구사항 지표 출력
figure('Name', 'Task 6(b) closed-loop scenarios', 'Position', [100 100 1100 800]);
try, theme(gcf, 'light'); catch, end   % 다크 모드에서도 흰 배경으로 저장 (R2025a+)
scs = cfg.closed_loop.scenarios;
for k = 1:numel(scs)
    sc = scs(k);
    r = task6_closed_loop.simulate_output_feedback(model, K, L, sc, cfg);
    ol = task6_closed_loop.simulate_output_feedback(model, zeros(1, n), zeros(n, 1), sc, cfg);
    % 회복: 외란 종료(또는 시작) 후 |y| <= recovery_band를 recovery_hold 동안 유지하기 시작한 시각
    t_ref = max(sc.offset, 0);
    inb = abs(r.y) <= cfg.recovery_band;
    nh = round(cfg.recovery_hold / cfg.sample_time);
    t_rec = Inf;
    for i = find(r.t >= t_ref).'
        if i + nh <= numel(r.t) && all(inb(i:i+nh)), t_rec = r.t(i) - t_ref; break; end
    end
    if ol.E_y > 1e-12
        ratio_str = sprintf('%.3f', r.E_y / ol.E_y);
    else
        ratio_str = 'n/a (OL E_y = 0)';    % 잡음만 있는 상황: 개루프 출력이 0
    end
    fprintf('[Task 6(b)] %-12s E_y/E_y(OL) %s | E_y %.3g | peak|u| %5.2f | 포화 비율 %.3f | 회복 %.3f s\n', ...
        sc.name, ratio_str, r.E_y, r.peak_u, r.sat_fraction, t_rec);
    subplot(numel(scs), 3, 3*k-2);
    plot(ol.t, ol.y, 'Color', [0.6 0.6 0.6]); hold on; plot(r.t, r.y, 'b', 'LineWidth', 1.1);
    grid on; ylabel(sprintf('%s\ny [mV]', sc.name));
    if k == 1, title('output y (gray: open loop)'); end
    subplot(numel(scs), 3, 3*k-1);
    plot(r.t, r.u_req, 'Color', [1 0.6 0.6]); hold on; plot(r.t, r.u, 'r', 'LineWidth', 1.1);
    plot(r.t([1 end]), cfg.u_max*[1 1], 'k:', r.t([1 end]), -cfg.u_max*[1 1], 'k:');
    grid on; ylabel('u [mA]');
    if k == 1, title('u_{req} (light) and u_{actual}'); end
    subplot(numel(scs), 3, 3*k);
    semilogy(r.t, max(r.est_error, 1e-12), 'k', 'LineWidth', 1.1); grid on; ylabel('||x - x_{hat}||');
    if k == 1, title('estimation error'); end
end
for k = numel(scs)*3-2:numel(scs)*3, subplot(numel(scs), 3, k); xlabel('t [s]'); end
print(gcf, fullfile(fig_dir, 'task6b_scenarios.png'), '-dpng', '-r150');
