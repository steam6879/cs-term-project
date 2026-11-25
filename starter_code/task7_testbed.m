classdef task7_testbed
    %TASK7_TESTBED Task 7 — 환자 이식 준비.
    %
    %   아래의 `% === TODO [Task 7] ===` 블록을 구현한 뒤 명령 창에서
    %
    %       task7_testbed.main()
    %
    %   을 실행하면 이식 전 조건을 점검하고 controller_submission.mat을 만듦.

    methods (Static)
        function [ok, messages] = check_submission(model, identified, K, L, rho, observer_poles)
            %CHECK_SUBMISSION 제출 전에 제어기가 제출 조건을 만족하는지 점검함.
            %
            %   인자(Parameters)
            %   ----------------
            %   model : struct (A, B, C, D)
            %       제어기 설계 모델.
            %   identified : struct (A, B, C, D)
            %       Task 2에서 식별한 모델.
            %   K : double (1×n)
            %       상태 피드백 이득.
            %   L : double (n×1)
            %       추정기 이득.
            %   rho : double
            %       LQR 가중치.
            %   observer_poles : double (n×1), 복소수 가능
            %       추정기 목표 극점.
            %
            %   반환값(Returns)
            %   ---------------
            %   ok : logical
            %       모든 조건을 만족하면 true.
            %   messages : cell (문자열)
            %       만족하지 못한 조건 설명. ok가 true이면 빈 셀.
            %
            %   점검 조건: 두 모델 모두 1~6차 SISO이고 D = 0, 모든 값이 유한한 실수,
            %   두 모델의 전달함수가 같음(id_frf.mat 주파수에서 상대오차 1e-6 미만),
            %   K·L·observer_poles의 크기가 n과 일치, rho > 0, K가 Q = rho*C'*C, R = 1의
            %   LQR 해와 상대오차 1e-5 이내로 일치, eig(A - L C)가 observer_poles와
            %   상대오차 1e-5 이내로 일치, eig(A - B K)와 eig(A - L C)가 모두 좌반면.

            % === TODO [Task 7] ===
            % 힌트: `lqr`, `eig`, `freqresp`, `isfinite`
            error('TODO:Task7', 'TODO [Task 7]: check_submission()를 구현하십시오.');
        end

        function main()
            %MAIN 이식 전 조건을 점검하고 제출 파일과 제어기 스펙 시트를 만듦.
            % --- Task 7: 이식 전 조건 점검, 제출 파일 작성, 제어기 스펙 시트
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
        end
    end
end
