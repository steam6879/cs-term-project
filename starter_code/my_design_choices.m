function d = my_design_choices()
%MY_DESIGN_CHOICES 보고서의 설계 결정을 한곳에 모아 반환함.
%
%   Task 2~7의 main()은 모두 이 함수에서 설계 결정을 읽어 옴. 보고서에 쓴
%   값과 같은 값을 넣을 것.
%
%   반환값(Returns)
%   ---------------
%   d : struct
%       candidates      1×3 struct 배열 (name, poles, zeros, dc_gain).
%                       Bode 선도에서 읽은 2·4·6차 후보. poles, zeros는 열벡터 [rad/s],
%                       dc_gain은 저주파 이득 [mV/mA].
%       selected_order  Task 2에서 최종 선택한 모델 차수 (2, 4, 6 중 하나).
%       rho_grid        Task 4에서 비교할 LQR 가중치 (cfg.rho_range 안, 로그 간격, 5개 이상).
%       rho             Task 4에서 선택한 LQR 가중치 (cfg.rho_range 안).
%       observer_factor Task 5에서 선택한 추정기 감쇠율 배수.

% === TODO [Task 2(b)] ===
% 힌트: 복소 극점은 켤레 쌍을 모두 넣음. 영점이 없으면 [].
% 복소 극점 쌍은 natural frequency wn [rad/s]와 damping ratio zeta로 지정함:
%   s = -zeta*wn +/- j*wn*sqrt(1 - zeta^2)   (local function cpair 참고)
% 저주파 이득: 0.5-3 Hz 구간 진폭비 평탄부 -28.3 dB -> g = 10^(-28.3/20) = 0.0385 mV/mA
g = 0.0385;
% 2 -> 4 -> 6차는 nested 구조: 각 후보는 앞 후보의 극점을 모두 포함함.
% 2차: 가장 낮은 꺾임. 진폭이 평탄부에서 벗어나기 시작하고 위상이 -45도를 지나는
%      약 31 rad/s를 꺾임 주파수로 읽음. 공진 peak가 없으므로 감쇠가 큰 복소 극점 쌍
%      (wn = 31, zeta = 0.8). 극점만 있으면 이후 진폭·위상이 측정보다 훨씬 빨리 떨어짐.
p2 = cpair(31, 0.80);
% 4차: 100~250 rad/s 구간의 추가 위상 lag(-85 -> -140도)와 진폭 감소를 더 높은
%      주파수의 복소 극점 쌍으로 설명 (wn = 156, zeta = 0.6, 공진 peak 없음).
p4 = [p2; cpair(156, 0.60)];
% 6차: 극점만으로는 "위상 lag는 큰데 진폭은 거의 평탄한" 특징을 설명할 수 없음.
%      실수 극점 -21.5와 이중 영점 -26 (pole-zero doublet)이 저주파 위상을 보태고,
%      이중 영점 -220이 100 rad/s 이후 진폭 기울기를 완만하게 함.
%      실수 극점 -800은 측정 대역(<= 251 rad/s) 밖의 고주파 roll-off를 줌.
p6 = [p4; -21.5; -800];
z6 = [-26; -26; -220; -220];
d.candidates = struct( ...
    'name',    {'2-state', '4-state', '6-state'}, ...
    'poles',   {p2, p4, p6}, ...
    'zeros',   {[], [], z6}, ...
    'dc_gain', {g, g, g});

% === TODO [Task 2(c)] ===
d.selected_order = 6;

% === TODO [Task 4(a)] ===
% 1 <= rho <= 1e4 범위를 로그 간격 9개로 나눔 (decade당 2개).
d.rho_grid = logspace(0, 4, 9);

% === TODO [Task 4(d)] ===
% 시험 외란 펄스에서 E_y 비 <= 0.45를 만족하는 가장 작은 grid 값 (E_y 비 0.404).
% rho를 더 키우면 E_y 비는 줄지만 자극 에너지와 peak |u|가 커져, 큰 발작에서
% 40 mA 포화 비율(<= 5%)을 지키기 어려워짐. 필요 이상의 자극을 쓰지 않는 쪽을 택함.
d.rho = 1000;

% === TODO [Task 5(c)] ===
% 배수 6은 Ackermann 배치 오차가 1e-10 이상이라 제외. 배수 4는 배수 2보다 초기 오차
% 수렴이 약 1.6배 빠르지만(t_1pct 0.12 s vs 0.19 s), ||L||이 약 100배 커져 측정 잡음에
% 의한 추정 오차가 약 8배, 잡음성 자극 성분이 약 2.4배 커짐. 따라서 배수 2를 택함.
d.observer_factor = 2;
end

function p = cpair(wn, zeta)
%CPAIR natural frequency wn와 damping ratio zeta로 복소 켤레 극점 쌍(열벡터)을 만듦.
wd = wn*sqrt(1 - zeta^2);
p = [-zeta*wn + 1j*wd; -zeta*wn - 1j*wd];
end
