classdef task5_estimator
    %TASK5_ESTIMATOR Task 5 — Full-state estimator 설계.
    %
    %   아래의 `% === TODO [Task 5(x)] ===` 블록을 모두 구현하고
    %   my_design_choices.m의 TODO [Task 5(c)]를 채운 뒤 명령 창에서
    %
    %       task5_estimator.main()
    %
    %   을 실행하면 Task 5 검증 값이 출력됨. Task 4의 design_lqr를 사용함.

    methods (Static)
        function pe = scale_observer_poles(pc, factor)
            %SCALE_OBSERVER_POLES 제어기 극점으로부터 추정기 목표 극점을 만듦.
            %
            %   각 극점의 실수부(감쇠율)에만 factor를 곱하고 허수부는 유지함.
            %
            %   인자(Parameters)
            %   ----------------
            %   pc : double (n×1), 복소수 가능
            %       제어기 극점 eig(A - B K) [rad/s].
            %   factor : double (> 1)
            %       감쇠율 배수.
            %
            %   반환값(Returns)
            %   ---------------
            %   pe : double (n×1), 복소수 가능
            %       추정기 목표 극점 [rad/s].

            % === TODO [Task 5(a)] ===
            % 감쇠율(실수부)만 factor배, 진동 주파수(허수부)는 유지
            pe = factor * real(pc(:)) + 1j * imag(pc(:));
        end

        function out = design_estimator(model, pe)
            %DESIGN_ESTIMATOR 관측기 Ackermann 공식으로 전차수 추정기 이득을 계산함.
            %
            %   L = phi_d(A) * inv(Wo) * [0; ...; 0; 1], phi_d(s) = prod(s - pe),
            %   Wo = [C; CA; ...; CA^(n-1)]. Wo가 정칙(det(Wo) ~= 0)이어야 함.
            %
            %   인자(Parameters)
            %   ----------------
            %   model : struct (A, B, C, D)
            %       설계 모델.
            %   pe : double (n×1), 복소수 가능
            %       추정기 목표 극점 [rad/s].
            %
            %   반환값(Returns)
            %   ---------------
            %   out : struct
            %       L                 추정기 이득 (n×1).
            %       achieved          실제 배치된 극점 eig(A - L C) (n×1).
            %       assignment_error  목표 극점과 실제 극점의 최대 거리를
            %                         max(1, max|pe|)로 나눈 상대 오차.
            %       reliable          assignment_error < 1e-10이면 true.

            % === TODO [Task 5(b)] ===
            % 힌트: `poly`, `polyvalm`, `obsv`
            A = model.A; C = model.C;
            n = size(A, 1);
            pe = pe(:);
            Wo = obsv(A, C);                         % [C; CA; ...; CA^(n-1)]
            phi = real(poly(pe));                    % 목표 특성다항식 phi_d(s) = prod(s - pe)
            en = [zeros(n-1, 1); 1];
            % 관측기 Ackermann 공식: L = phi_d(A) * inv(Wo) * e_n  (inv 대신 \ 로 풂)
            out.L = polyvalm(phi, A) * (Wo \ en);
            out.achieved = eig(A - out.L * C);       % det[sI - (A - L C)] = 0 의 근
            % 목표 극점마다 가장 가까운 (아직 짝지어지지 않은) 실제 극점과의 거리
            ach = out.achieved;
            dist = zeros(n, 1);
            for i = 1:n
                [dist(i), j] = min(abs(ach - pe(i)));
                ach(j) = Inf;                        % 같은 극점을 두 번 쓰지 않음
            end
            out.assignment_error = max(dist) / max(1, max(abs(pe)));
            out.reliable = out.assignment_error < 1e-10;
        end

        function out = simulate_estimation_error(model, K, L, est, sample_time)
            %SIMULATE_ESTIMATION_ERROR 추정 오차의 수렴과 측정 잡음의 영향을 계산함.
            %
            %   오차 동역학 d(x~)/dt = (A - L C) x~ - L v를 쓰며, 자극 명령에서 추정 오차가
            %   만드는 성분은 u = -K x^ = -K x + K x~ 이므로 K x~ 임.
            %
            %   인자(Parameters)
            %   ----------------
            %   model : struct (A, B, C, D)
            %       설계 모델.
            %   K : double (1×n)
            %       상태 피드백 이득.
            %   L : double (n×1)
            %       추정기 이득.
            %   est : struct
            %       project_config().estimator (duration, initial_error, noise_std,
            %       seed, tail_start).
            %   sample_time : double
            %       측정 잡음 v가 갱신되는 간격 [s]. 간격 사이에서는 값을 유지함.
            %
            %   반환값(Returns)
            %   ---------------
            %   out : struct
            %       t              시간 열벡터 [s], 0:sample_time:duration.
            %       err_clean      잡음 없이 초기 오차 x~(0) = initial_error*ones(n,1)에서
            %                      시작한 오차 노름 ||x~(t)||.
            %       err_noisy      같은 초기 오차에 잡음 v를 더한 오차 노름.
            %       du_noise       초기 오차 0, 잡음만 있을 때 자극 명령 성분 K x~(t) [mA].
            %       t_1pct         err_clean이 처음 값의 1% 이하로 내려가 끝까지 유지되기 시작한 시각 [s].
            %                      기록 구간 안에서 도달하지 못하면 Inf.
            %       noisy_tail_rms t >= tail_start 구간 err_noisy의 RMS.
            %       du_rms         t >= tail_start 구간 du_noise의 RMS [mA].
            %   잡음은 RandStream('mt19937ar', 'Seed', est.seed)로 만든 정규 분포 수열에
            %   noise_std를 곱한 값임.

            % === TODO [Task 5(c)] ===
            % 힌트: `ss`, `lsim`, `RandStream`, `vecnorm`
            A = model.A; C = model.C;
            n = size(A, 1);
            t = (0:sample_time:est.duration).';
            stream = RandStream('mt19937ar', 'Seed', est.seed);
            v = est.noise_std * randn(stream, numel(t), 1);   % 측정 잡음 [mV], sample_time마다 갱신
            % 오차 동역학 d(x~)/dt = (A - L C) x~ - L v,  출력 [x~; K x~]
            sys_e = ss(A - L*C, -L, [eye(n); K], zeros(n+1, 1));
            x0 = est.initial_error * ones(n, 1);
            Y_clean = lsim(sys_e, zeros(size(t)), t, x0, 'zoh');   % 잡음 없음, 초기 오차만
            Y_noisy = lsim(sys_e, v, t, x0, 'zoh');                % 초기 오차 + 잡음
            Y_noise = lsim(sys_e, v, t, zeros(n, 1), 'zoh');       % 잡음만
            out.t = t;
            out.err_clean = vecnorm(Y_clean(:, 1:n), 2, 2);
            out.err_noisy = vecnorm(Y_noisy(:, 1:n), 2, 2);
            out.du_noise = Y_noise(:, n+1);                        % u = -K x + K x~ 의 K x~ 성분
            % 1% 정착 시각: 마지막으로 1%를 넘은 다음 샘플
            thr = 0.01 * out.err_clean(1);
            last_above = find(out.err_clean > thr, 1, 'last');
            if isempty(last_above)
                out.t_1pct = t(1);
            elseif last_above == numel(t)
                out.t_1pct = Inf;
            else
                out.t_1pct = t(last_above + 1);
            end
            tail = t >= est.tail_start;
            out.noisy_tail_rms = sqrt(mean(out.err_noisy(tail).^2));
            out.du_rms = sqrt(mean(out.du_noise(tail).^2));
        end

        function main()
            %MAIN Task 5 검증 값을 출력함.
            % --- Task 5(a): 선택한 rho의 제어기 극점과 배수별 추정기 목표 극점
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

            % --- Task 5(b)-(c): 배수별 추정기 이득, 초기 오차 수렴과 잡음 영향 비교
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
        end
    end
end
