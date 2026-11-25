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
d.candidates = struct( ...
    'name',    {'2-state', '4-state', '6-state'}, ...
    'poles',   {[], [], []}, ...
    'zeros',   {[], [], []}, ...
    'dc_gain', {NaN, NaN, NaN});

% === TODO [Task 2(c)] ===
d.selected_order = NaN;

% === TODO [Task 4(a)] ===
d.rho_grid = [];

% === TODO [Task 4(d)] ===
d.rho = NaN;

% === TODO [Task 5(c)] ===
d.observer_factor = NaN;
end
