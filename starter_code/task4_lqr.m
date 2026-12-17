classdef task4_lqr
    %TASK4_LQR Task 4 — LQR 설계.
    %
    %   아래의 `% === TODO [Task 4(x)] ===` 블록을 모두 구현하고
    %   my_design_choices.m의 TODO [Task 4(a)], [Task 4(d)]를 채운 뒤 명령 창에서
    %
    %       task4_lqr.main()
    %
    %   을 실행하면 Task 4 검증 값이 출력됨.

    methods (Static)
        function [K, poles] = design_lqr(model, rho)
            %DESIGN_LQR 출력 가중 비용 J = ∫(rho y^2 + u^2)dt의 LQR 이득을 계산함.
            %
            %   인자(Parameters)
            %   ----------------
            %   model : struct (A, B, C, D)
            %       설계 모델 (Task 2에서 선택한 모델). 출력은 y = C x.
            %   rho : double (> 0)
            %       출력 가중치.
            %
            %   반환값(Returns)
            %   ---------------
            %   K : double (1×n)
            %       상태 피드백 이득 (u = -K x). Q = rho*C'*C, R = 1에 대한 LQR 해.
            %   poles : double (n×1)
            %       폐루프 극점 [rad/s]. det(sI - (A - B K)) = 0의 근.

            % === TODO [Task 4(a)] ===
            % 힌트: `lqr`, `eig`
            A = model.A; B = model.B; C = model.C;
            Q = rho * (C.' * C);      % 출력 가중: x'Qx = rho * y^2
            R = 1;                    % 자극 가중: u^2
            K = lqr(A, B, Q, R);      % J = int (rho y^2 + u^2) dt 를 최소화하는 u = -K x
            poles = eig(A - B*K);     % 폐루프 극점: det[sI - (A - B K)] = 0
            [~, ord] = sort(abs(poles));
            poles = poles(ord);
        end

        function out = simulate_state_feedback(model, K, test)
            %SIMULATE_STATE_FEEDBACK 시험 외란 펄스에 대한 상태 피드백 선형 응답을 계산함.
            %
            %   모델은 dx/dt = A x + B (u + d), y = C x, u = -K x이며 초기 상태는 0임.
            %   K = zeros(1, n)이면 개루프 응답임.
            %
            %   인자(Parameters)
            %   ----------------
            %   model : struct (A, B, C, D)
            %       설계 모델.
            %   K : double (1×n)
            %       상태 피드백 이득.
            %   test : struct
            %       project_config().lqr_test (duration, dt, amplitude, onset, offset).
            %       시험 외란 d(t) = amplitude (onset <= t < offset), 그 밖에는 0 [mA].
            %
            %   반환값(Returns)
            %   ---------------
            %   out : struct
            %       t       시간 열벡터 [s], 0:dt:duration.
            %       y       출력 [mV].
            %       u       자극 명령 [mA].
            %       E_y     출력 편차 에너지 ∫ y^2 dt [mV^2·s].
            %       E_u     자극 에너지 ∫ u^2 dt [mA^2·s].
            %       peak_u  max |u| [mA].

            % === TODO [Task 4(c)] ===
            % 힌트: `ss`, `lsim`, `trapz`
            A = model.A; B = model.B; C = model.C;
            t = (0:test.dt:test.duration).';
            d = test.amplitude * double(t >= test.onset & t < test.offset);   % 시험 외란 펄스 [mA]
            % 폐루프: dx/dt = (A - B K) x + B d,  출력 [y; u] = [C; -K] x
            sys_cl = ss(A - B*K, B, [C; -K], [0; 0]);
            Y = lsim(sys_cl, d, t);
            out.t = t;
            out.y = Y(:, 1);
            out.u = Y(:, 2);
            out.E_y = trapz(t, out.y.^2);
            out.E_u = trapz(t, out.u.^2);
            out.peak_u = max(abs(out.u));
        end

        function [summary, poles] = sweep_rho(model, rho_grid, test, u_max)
            %SWEEP_RHO 여러 rho에 대해 극점, 출력 에너지, 자극 노력을 비교함.
            %
            %   인자(Parameters)
            %   ----------------
            %   model : struct (A, B, C, D)
            %       설계 모델.
            %   rho_grid : double 벡터
            %       비교할 rho 값.
            %   test : struct
            %       project_config().lqr_test.
            %   u_max : double
            %       자극 명령 한계 [mA].
            %
            %   반환값(Returns)
            %   ---------------
            %   summary : table (행 = rho)
            %       rho, E_y_ratio (= E_y / 개루프 E_y), E_u, peak_u,
            %       u_margin (= u_max - peak_u), slowest_real (가장 느린 극점의 실수부).
            %   poles : double (n×numel(rho_grid))
            %       각 열이 해당 rho의 폐루프 극점.

            % === TODO [Task 4(c)] ===
            % 힌트: 개루프 기준값은 K = 0인 응답임.
            n = size(model.A, 1);
            ol = task4_lqr.simulate_state_feedback(model, zeros(1, n), test);   % 개루프 기준
            rho = rho_grid(:);
            nr = numel(rho);
            poles = zeros(n, nr);
            E_y_ratio = zeros(nr, 1); E_u = E_y_ratio; peak_u = E_y_ratio; slowest_real = E_y_ratio;
            for k = 1:nr
                [K, poles(:, k)] = task4_lqr.design_lqr(model, rho(k));
                r = task4_lqr.simulate_state_feedback(model, K, test);
                E_y_ratio(k) = r.E_y / ol.E_y;
                E_u(k) = r.E_u;
                peak_u(k) = r.peak_u;
                slowest_real(k) = max(real(poles(:, k)));
            end
            u_margin = u_max - peak_u;
            summary = table(rho, E_y_ratio, E_u, peak_u, u_margin, slowest_real);
        end

        function main()
            %MAIN Task 4 검증 값을 출력함.
            % --- Task 4(a): rho별 LQR 이득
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

            % --- Task 4(b): rho에 따른 폐루프 극점 이동
            poles = zeros(size(model.A, 1), numel(choices.rho_grid));
            for k = 1:numel(choices.rho_grid)
                [~, poles(:, k)] = task4_lqr.design_lqr(model, choices.rho_grid(k));
            end
            fprintf('[Task 4(b)] 폐루프 극점 (열 = rho):\n'); disp(poles);

            % --- Task 4(c): 시험 외란 펄스 응답의 성능 비교
            summary = task4_lqr.sweep_rho(model, choices.rho_grid, cfg.lqr_test, cfg.u_max);
            fprintf('[Task 4(c)] rho별 성능 비교:\n'); disp(summary);

            % --- Task 4(d): 선택한 rho
            assert(isfinite(choices.rho), 'Task4:Choices', ...
                'my_design_choices.m의 TODO [Task 4(d)]를 채우십시오.');
            assert(choices.rho >= cfg.rho_range(1) && choices.rho <= cfg.rho_range(2), 'Task4:Choices', ...
                'rho는 cfg.rho_range 범위 안에 있어야 함.');
            [K, p] = task4_lqr.design_lqr(model, choices.rho);
            r = task4_lqr.simulate_state_feedback(model, K, cfg.lqr_test);
            fprintf('[Task 4(d)] rho = %g | 가장 느린 극점 실수부 %.2f | peak |u| %.3f | E_u %.4f\n', ...
                choices.rho, max(real(p)), r.peak_u, r.E_u);
        end
    end
end
