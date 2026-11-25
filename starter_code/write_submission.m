function write_submission(filename, model, identified, K, L, rho, observer_poles)
%WRITE_SUBMISSION 제어기 제출 파일(controller_submission.mat)을 저장함 (수정 금지).
%
%   인자(Parameters)
%   ----------------
%   filename : char
%       저장할 MAT 파일 경로.
%   model : struct (A, B, C, D)
%       제어기 설계에 사용한 모델. Task 2에서 선택한 모델 또는 입출력 특성이 같은
%       상태 좌표 변환 모델. 연속시간 [s].
%   identified : struct (A, B, C, D)
%       Task 2에서 선택한 모델. 연속시간 [s].
%   K : double (1×n)
%       상태 피드백 이득.
%   L : double (n×1)
%       추정기 이득.
%   rho : double
%       LQR 가중치.
%   observer_poles : double (n×1), 복소수 가능
%       추정기 설계에 요청한 극점.
%
%   저장 파일에는 double 배열만 들어감: version, A, B, C, D, K, L, xhat0, rho,
%   observer_poles, idA, idB, idC, idD. 추정기 초기 상태 xhat0는 0으로 둠.

A = model.A; B = model.B; C = model.C; D = model.D;
idA = identified.A; idB = identified.B; idC = identified.C; idD = identified.D;
version = 1; xhat0 = zeros(size(A, 1), 1);
observer_poles = observer_poles(:);
save(filename, 'version', 'A', 'B', 'C', 'D', 'K', 'L', 'rho', ...
    'observer_poles', 'xhat0', 'idA', 'idB', 'idC', 'idD', '-v7');
end
