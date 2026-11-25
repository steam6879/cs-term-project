function cfg = project_config()
%PROJECT_CONFIG 텀 프로젝트 공통 상수와 시험 조건을 반환함 (수정 금지).
%
%   반환값(Returns)
%   ---------------
%   cfg : struct
%       data_dir                  데이터 폴더(data/) 경로.
%       u_max                     자극 명령 한계 [mA].
%       sample_time               데이터 기록 간격 [s].
%       noise_std                 발작 시험 기록의 측정 잡음 표준편차 [mV].
%       event_onset, event_offset 공개 발작 기록에서 발작 유발 입력이 들어오는 구간 [s].
%       target_energy_ratio       출력 편차 에너지 비(폐루프/개루프) 목표 상한.
%       max_saturation_fraction   자극 명령 포화 비율 상한.
%       recovery_band             회복 판정 대역 [mV].
%       recovery_hold             회복 판정 유지 시간 [s].
%       cancellation_gaps         Task 3 극점–영점 근접 상쇄 시험의 상대 간격.
%       rho_range                 Task 4의 LQR 가중치 rho 탐색 범위 [하한 상한].
%       lqr_test                  Task 4 선형 비교 시험 조건(struct).
%       estimator                 Task 5 추정기 비교 시험 조건(struct).
%       closed_loop               Task 6 폐루프 시뮬레이션 조건(struct).
%
%   Task 4~6의 선형 시험에서 시험 외란은 모델 입력 채널에 더해지는 등가 펄스이며,
%   초기 상태는 Task 2에서 선택한 모델의 상태 좌표 기준임.

here = fileparts(mfilename('fullpath'));
cfg.data_dir = fullfile(here, 'data');

% 자극 장치와 기록
cfg.u_max = 40;
cfg.sample_time = 0.005;
cfg.noise_std = 0.02;
cfg.event_onset = 2;
cfg.event_offset = 5;

% 성능 요구사항
cfg.target_energy_ratio = 0.45;
cfg.max_saturation_fraction = 0.05;
cfg.recovery_band = 0.12;
cfg.recovery_hold = 0.5;

% Task 3: 극점–영점 근접 상쇄 시험의 상대 간격 |p - z|/|p|
cfg.cancellation_gaps = [0.2 0.1 0.05 0.02 0.01 0.005 0.002 0.001];

% Task 4: rho 탐색 범위
cfg.rho_range = [1 1e4];

% Task 4: 시험 외란 펄스 d(t) = amplitude (onset <= t < offset)
cfg.lqr_test = struct('duration', 3, 'dt', 0.001, ...
    'amplitude', 20, 'onset', 0.5, 'offset', 1.5);

% Task 5: 초기 추정 오차 = initial_error * ones(n,1), 측정 잡음은 sample_time마다 갱신
cfg.estimator = struct('factors', [2 4 6], 'duration', 1, ...
    'initial_error', 0.15, 'noise_std', 0.02, 'seed', 412, 'tail_start', 0.5);

% Task 6: 적분 간격과 네 가지 시나리오
% initial_state: 플랜트 초기 상태 = initial_state * ones(n,1), 추정기 초기 상태 = 0
cfg.closed_loop.dt = 0.0005;
cfg.closed_loop.scenarios = [ ...
    struct('name', 'initial',     'duration', 1, 'initial_state', 0.2, ...
           'amplitude', 0,   'onset', 0,   'offset', 0,   'noise_std', 0,    'seed', 601), ...
    struct('name', 'disturbance', 'duration', 3, 'initial_state', 0, ...
           'amplitude', 20,  'onset', 0.5, 'offset', 1.5, 'noise_std', 0,    'seed', 602), ...
    struct('name', 'noise',       'duration', 3, 'initial_state', 0, ...
           'amplitude', 0,   'onset', 0,   'offset', 0,   'noise_std', 0.02, 'seed', 603), ...
    struct('name', 'saturation',  'duration', 3, 'initial_state', 0, ...
           'amplitude', 150, 'onset', 0.5, 'offset', 1.5, 'noise_std', 0.02, 'seed', 604)];
end
