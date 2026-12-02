# Changelog

## 1.2.1 (2026-12-02)

## What's Changed
* fix: fall back to default branch when base-ref has no snapshots (stacked PR support) by @szpraat in https://github.com/camunda/infra-global-github-actions/pull/739
* fix(assert-camunda-git-emails): allow noreply@anthropic.com in email allowlist by @claude[bot] in https://github.com/camunda/infra-global-github-actions/pull/742
* fix: key pre-existing dep filter on base-sha, not latest snapshot by @szpraat in https://github.com/camunda/infra-global-github-actions/pull/741
* chore(deps): update quay.io/argoproj/argocd docker tag to v3.4.5 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/745
* chore(deps): update pre-commit hook renovatebot/pre-commit-hooks to v43.257.7 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/746
* chore(deps): update pre-commit hook renovatebot/pre-commit-hooks to v43.258.0 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/747
* chore(deps): update pre-commit hook renovatebot/pre-commit-hooks to v43.259.0 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/748
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/743
* feat: fail closed on unverified head snapshot in dependency-vuln-check by @szpraat in https://github.com/camunda/infra-global-github-actions/pull/749
* fix: detect runner aborts from raw job logs instead of annotations by @cmur2 in https://github.com/camunda/infra-global-github-actions/pull/744
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/750
* feat: self-mint app tokens and classify failures in ensure-pr-passes-merge-queue by @bkenez in https://github.com/camunda/infra-global-github-actions/pull/754
* chore(deps): update dependency fossas/fossa-cli to v3.17.13 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/755
* chore(deps): update pre-commit hook renovatebot/pre-commit-hooks to v43.269.1 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/756
* chore(deps): update pre-commit hook renovatebot/pre-commit-hooks to v43.270.0 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/760
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/759
* chore(deps): update slackapi/slack-github-action action to v4 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/758
* chore(deps): update actions/setup-node action to v7 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/757
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/761
* chore(deps): update dependency fossas/fossa-cli to v3.17.14 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/762
* chore(deps): update pre-commit hook renovatebot/pre-commit-hooks to v43.280.4 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/764
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/766
* chore(deps): update dependency pre-commit to v4.6.1 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/763
* chore(deps): update actions/setup-python action to v7 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/765
* fix: make preview-env clean catch-all step best-effort by @cmur2 in https://github.com/camunda/infra-global-github-actions/pull/768
* chore(deps): update dependency fossas/fossa-cli to v3.17.15 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/770
* chore(deps): update quay.io/argoproj/argocd docker tag to v3.4.6 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/771
* chore(deps): update pre-commit hook renovatebot/pre-commit-hooks to v44 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/773
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/767
* chore: create placeholder for ubicloud test by @Kerruba in https://github.com/camunda/infra-global-github-actions/pull/769
* chore(deps): update dependency fossas/fossa-cli to v3.17.16 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/774
* chore(deps): update pre-commit hook renovatebot/pre-commit-hooks to v44.14.10 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/775
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/777
* fix: pin vault-action and create-github-app-token to full-length SHAs by @leiicamundi in https://github.com/camunda/infra-global-github-actions/pull/779
* ci: pin every GitHub Action to a commit SHA and enforce it with zizmor by @kellervater in https://github.com/camunda/infra-global-github-actions/pull/781
* ci: inline pre-commit so the pinning gate can run by @leiicamundi in https://github.com/camunda/infra-global-github-actions/pull/783
* feat: add matrix-outputs-read by @leiicamundi in https://github.com/camunda/infra-global-github-actions/pull/784
* chore(deps): update pre-commit hook renovatebot/pre-commit-hooks to v44.30.2 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/787
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/780
* fix(actionlint): install from verified release assets instead of curl | bash by @leiicamundi in https://github.com/camunda/infra-global-github-actions/pull/789
* fix(renovate): match the actual packageName for pre-commit automerge by @kellervater in https://github.com/camunda/infra-global-github-actions/pull/788
* chore(deps): update dependency pre-commit to v4.6.2 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/786
* chore(deps): update codex-/return-dispatch action to v4 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/772
* chore(deps): update mikefarah/yq action to v4.53.6 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/793
* chore(deps): update docker/setup-buildx-action action to v4.3.0 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/795
* chore(deps): update pre-commit hook renovatebot/pre-commit-hooks to v44.39.1 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/796
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/790
* chore(deps): update dependency fossas/fossa-cli to v3.18.1 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/794
* docs(submit-aborted-gha-status): clarify shutdown-signal filtering and OOM reconciliation by @clementnero in https://github.com/camunda/infra-global-github-actions/pull/798
* chore(deps): update dependency fossas/fossa-cli to v3.18.2 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/799
* chore(deps): update pre-commit hook renovatebot/pre-commit-hooks to v44.50.3 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/800
* chore(deps): update pre-commit hook renovatebot/pre-commit-hooks to v44.51.0 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/801
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/797
* chore(deps): update docker/setup-qemu-action action to v4.3.0 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/802
* chore(deps): update pre-commit hooks by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/803
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/805
* chore(deps): update s4u/setup-maven-action action to v1.21.0 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/804
* feat(automerge): add opt-in author filter by @kellervater in https://github.com/camunda/infra-global-github-actions/pull/807
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/806
* fix(preview-env): stop word splitting shattering PR JSON in clean job by @szpraat in https://github.com/camunda/infra-global-github-actions/pull/808
* feat(renovate): add preset tracking per-action release versions by @kellervater in https://github.com/camunda/infra-global-github-actions/pull/810
* feat(release): onboard all remaining root-level actions to release-please by @kellervater in https://github.com/camunda/infra-global-github-actions/pull/811
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/809
* docs: document the Renovate preset and restructure the README by @kellervater in https://github.com/camunda/infra-global-github-actions/pull/812
* feat: add ability to switch to ARM-based FOSSA CLI by @Kerruba in https://github.com/camunda/infra-global-github-actions/pull/813
* chore: adds bootstrap-sha to support first release of kubernetes-image-replace and fix FOSSA release by @Kerruba in https://github.com/camunda/infra-global-github-actions/pull/814
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/815
* chore(deps): update dependency fossas/fossa-cli to v3.18.4 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/816
* chore(deps): update pre-commit hooks by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/817
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/818
* fix(fossa): survive a reset connection when downloading the FOSSA CLI by @yanavasileva in https://github.com/camunda/infra-global-github-actions/pull/819
* docs(submit-test-status): document the test_status values producers actually send by @cmur2 in https://github.com/camunda/infra-global-github-actions/pull/821
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/820
* docs(submit-test-status): document test_status meanings by @cmur2 in https://github.com/camunda/infra-global-github-actions/pull/822
* docs: lead vault-action examples with JWT auth by @kellervater in https://github.com/camunda/infra-global-github-actions/pull/824
* fix: migrate Vault auth from AppRole to JWT/OIDC by @kellervater in https://github.com/camunda/infra-global-github-actions/pull/825
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/823
* chore(deps): update docker/build-push-action action to v7.4.0 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/827
* chore(deps): update pre-commit hook renovatebot/pre-commit-hooks to v44.103.1 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/830
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/831
* chore(deps): update docker/setup-qemu-action action to v4.4.0 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/829
* chore(deps): update docker/setup-buildx-action action to v4.4.1 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/828
* fix(fossa): use curl's default exponential backoff on retry by @yanavasileva in https://github.com/camunda/infra-global-github-actions/pull/826
* fix(actionlint): accept ubuntu-26.04 as a valid runner label by @wollefitz in https://github.com/camunda/infra-global-github-actions/pull/834
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/833
* fix: stamp CI Analytics report_time in UTC by @cmur2 in https://github.com/camunda/infra-global-github-actions/pull/835
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/836
* chore(deps): update dependency ubuntu to v26 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/832
* chore(deps): update pre-commit hook renovatebot/pre-commit-hooks to v44.115.9 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/839
* chore(deps): update argocd cli to v3.5.3 by @clementnero in https://github.com/camunda/infra-global-github-actions/pull/842
* fix(fossa): retry transient GitHub API errors when fetching job info by @yanavasileva in https://github.com/camunda/infra-global-github-actions/pull/843
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/844
* chore(deps): update mikefarah/yq action to v4.54.1 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/845
* chore(deps): update pre-commit hook renovatebot/pre-commit-hooks to v44.132.2 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/846
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/847
* chore: include the build-duration-milliseconds github runner monitoring in the reusable workflow by @Kerruba in https://github.com/camunda/infra-global-github-actions/pull/751
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/848
* fix(submit-test-status): use $RUNNER_TEMP so container jobs work by @cmur2 in https://github.com/camunda/infra-global-github-actions/pull/850
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/851
* chore(deps): update actions/download-artifact action to v8.0.2 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/855
* chore(deps): update actions/upload-artifact action to v7.0.2 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/856
* chore(deps): update quay.io/argoproj/argocd docker tag to v3.5.4 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/857
* chore(deps): update pre-commit hook renovatebot/pre-commit-hooks to v44.149.1 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/860
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/859
* chore(deps): update actions/setup-node action to v7.1.0 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/858
* feat(generate-github-app-token-from-vault-secrets): let callers request a read-only contents token by @slolatte in https://github.com/camunda/infra-global-github-actions/pull/853
* fix(dependency-vuln-check): pick newest snapshotted ancestor and diagnose compare 502s by @liliancavalet in https://github.com/camunda/infra-global-github-actions/pull/854
* chore(deps): update quay.io/argoproj/argocd docker tag to v3.5.5 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/863
* chore(deps): update actions/create-github-app-token action to v3.3.0 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/864
* chore(deps): update dependency pre-commit to v4.7.0 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/865
* chore(deps): update pre-commit hooks by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/866
* chore(deps): update pre-commit hook renovatebot/pre-commit-hooks to v44.166.0 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/867
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/862
* fix(rerun-failed-run): retry the failed-logs download instead of swallowing it by @leiicamundi in https://github.com/camunda/infra-global-github-actions/pull/868
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/869
* feat(preview-env): add troubleshooting_tips input and mention registry retention by @wollefitz in https://github.com/camunda/infra-global-github-actions/pull/871
* chore: include new support for workload identity federation on submit-build-status by @Kerruba in https://github.com/camunda/infra-global-github-actions/pull/870
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/872
* chore(deps): update quay.io/argoproj/argocd docker tag to v3.5.6 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/873
* chore(deps): update docker/login-action action to v4.7.0 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/875
* chore(deps): update pre-commit hook renovatebot/pre-commit-hooks to v44.181.1 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/876
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/877
* chore(deps): update s4u/setup-maven-action action to v1.22.0 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/878
* chore(deps): update actions/setup-python action to v7.1.0 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/874
* feat(fossa): add oidc-login action and end-to-end smoketest by @kellervater in https://github.com/camunda/infra-global-github-actions/pull/880
* chore(deps): update dependency fossas/fossa-cli to v3.20.8 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/838
* chore(deps): update teleport-actions/setup action to v2 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/861
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/879
* chore(deps): update dependency fossas/fossa-cli to v3.20.10 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/882
* chore(deps): update pre-commit hooks by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/883
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/884
* fix(submit-build-status): keep monitor_fields JSON quotes intact by @Kerruba in https://github.com/camunda/infra-global-github-actions/pull/881
* fix(submit-build-status): pass inputs through env and JSON-escape row values by @Kerruba in https://github.com/camunda/infra-global-github-actions/pull/887
* chore(deps): update actions/add-to-project action to v2.0.1 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/888
* chore(deps): update amannn/action-semantic-pull-request action to v6.1.2 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/889
* chore(deps): update mikefarah/yq action to v4.54.2 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/890
* chore(deps): update docker/login-action action to v4.8.0 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/891
* chore(deps): update pre-commit hooks by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/892
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/885
* feat(vault-wrapped-secrets)!: hand Vault secrets to a job without OIDC by @kellervater in https://github.com/camunda/infra-global-github-actions/pull/895
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/896
* feat: deprecate Vault AppRole in generate-github-app-token-from-vault-secrets and rerun-failed-run by @kellervater in https://github.com/camunda/infra-global-github-actions/pull/894
* fix(vault-wrapped-secrets): point to Re-run all jobs when a wrapping token is spent by @kellervater in https://github.com/camunda/infra-global-github-actions/pull/897
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/898
* feat(add-to-monorepo-os): add pilot users' issues and PRs to the Monorepo OS board by @cmur2 in https://github.com/camunda/infra-global-github-actions/pull/899
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/900
* fix(add-to-monorepo-os): skip team review requests when backfilling by @cmur2 in https://github.com/camunda/infra-global-github-actions/pull/901
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/902
* chore(deps): update mikefarah/yq action to v4.54.3 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/904
* chore(deps): update codex-/return-dispatch action to v4.1.0 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/905
* chore(deps): update pre-commit hook renovatebot/pre-commit-hooks to v44.239.1 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/906
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/907
* feat: submit the GHA job ID to CI Analytics by @cmur2 in https://github.com/camunda/infra-global-github-actions/pull/903
* fix(add-to-monorepo-os): survive two runs adding the same pull request at once by @cmur2 in https://github.com/camunda/infra-global-github-actions/pull/909
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/908
* ci: add pilot users' issues and PRs in this repo to the Monorepo OS board by @cmur2 in https://github.com/camunda/infra-global-github-actions/pull/910
* feat(add-to-monorepo-os): add the Infrastructure team to the pilot by @cmur2 in https://github.com/camunda/infra-global-github-actions/pull/911
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/912
* ci: add Infrastructure team items here to the Monorepo OS board by @cmur2 in https://github.com/camunda/infra-global-github-actions/pull/913
* feat(apt-install): add resilient apt install action by @kellervater in https://github.com/camunda/infra-global-github-actions/pull/915
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/916
* chore(deps): update amannn/action-semantic-pull-request action to v6.1.3 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/918
* chore(deps): update dependency fossas/fossa-cli to v3.20.13 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/919
* chore(deps): update actions/create-github-app-token action to v3.4.0 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/920
* chore(deps): update slackapi/slack-github-action action to v4.1.0 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/923
* chore(deps): update pre-commit hook renovatebot/pre-commit-hooks to v44.257.6 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/921
* chore(deps): update pre-commit hook zizmorcore/zizmor-pre-commit to v1.33.0 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/924
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/922
* test(preview-env): add an end-to-end test of the Argo CD CLI usage by @kellervater in https://github.com/camunda/infra-global-github-actions/pull/927
* chore(deps): update quay.io/argoproj/argocd docker tag to v3.6.3 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/893
* fix: pin self-referenced actions to release SHAs by @clementnero in https://github.com/camunda/infra-global-github-actions/pull/929
* fix(vault-wrapped-secrets): keep the wrapping token out of the consuming job's log by @kellervater in https://github.com/camunda/infra-global-github-actions/pull/931
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/928
* chore(deps): update amannn/action-semantic-pull-request action to v6.1.4 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/934
* chore(deps): update dependency fossas/fossa-cli to v3.21.1 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/937
* chore(deps): update pre-commit hooks by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/939
* chore(deps): update pre-commit hook renovatebot/pre-commit-hooks to v45.4.0 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/940
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/938
* feat(renovate-preset): track release pins in all YAML files by @clementnero in https://github.com/camunda/infra-global-github-actions/pull/932
* docs: use SHA-pin placeholders in usage examples by @clementnero in https://github.com/camunda/infra-global-github-actions/pull/933
* feat(add-to-monorepo-os): add pull requests a pilot user is assigned to by @cmur2 in https://github.com/camunda/infra-global-github-actions/pull/945
* chore(renovate): automerge self-pinned maintenance actions by @kellervater in https://github.com/camunda/infra-global-github-actions/pull/942
* chore(deps): update dependency camunda/infra-global-github-actions/configure-maintenance-pull-request to v1.0.2 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/935
* chore(deps): update dependency camunda/infra-global-github-actions/generate-github-app-token-from-vault-secrets to v1.3.1 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/936
* docs(generate-github-app-token-from-vault-secrets): drop the deprecated AppRole usage example by @kellervater in https://github.com/camunda/infra-global-github-actions/pull/944

## New Contributors
* @claude[bot] made their first contribution in https://github.com/camunda/infra-global-github-actions/pull/742
* @yanavasileva made their first contribution in https://github.com/camunda/infra-global-github-actions/pull/819
* @slolatte made their first contribution in https://github.com/camunda/infra-global-github-actions/pull/853
* @liliancavalet made their first contribution in https://github.com/camunda/infra-global-github-actions/pull/854

**Full Changelog**: https://github.com/camunda/infra-global-github-actions/compare/renovate-pr-maintainer-1.2.0...renovate-pr-maintainer-1.2.1

## 1.2.0 (2026-07-04)

## What's Changed
* feat(renovate-pr-maintainer): surface merge-queue state instead of unknown by @clementnero in https://github.com/camunda/infra-global-github-actions/pull/734
* fix(renovate-pr-maintainer): flag conflicted human-edited PRs as stuck by @clementnero in https://github.com/camunda/infra-global-github-actions/pull/736
* feat: capture per-job network egress/ingress bytes by @clementnero in https://github.com/camunda/infra-global-github-actions/pull/733
* chore(deps): update dependency fossas/fossa-cli to v3.17.12 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/737
* chore(deps): update pre-commit hook renovatebot/pre-commit-hooks to v43.251.3 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/738


**Full Changelog**: https://github.com/camunda/infra-global-github-actions/compare/renovate-pr-maintainer-1.1.0...renovate-pr-maintainer-1.2.0

## 1.1.0 (2026-06-29)

## What's Changed
* chore(deps): update actions/checkout action to v7 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/723
* chore: adds workflow_ref value for new column to build_status_v2 table by @Kerruba in https://github.com/camunda/infra-global-github-actions/pull/725
* chore: release main by @infra-releases[bot] in https://github.com/camunda/infra-global-github-actions/pull/724
* feat(renovate-pr-maintainer): surface processed PRs as a structured output by @clementnero in https://github.com/camunda/infra-global-github-actions/pull/727
* chore(deps): update pre-commit hook renovatebot/pre-commit-hooks to v43.244.4 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/729
* chore(deps): update pre-commit hook renovatebot/pre-commit-hooks to v43.245.0 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/732
* chore(deps): update actions/cache action to v6 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/730
* chore(deps): update dcarbone/install-jq-action action to v4 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/731


**Full Changelog**: https://github.com/camunda/infra-global-github-actions/compare/renovate-pr-maintainer-1.0.0...renovate-pr-maintainer-1.1.0

## 1.0.0 (2026-06-20)

## What's Changed
* feat: add dependency-vuln-check action by @szpraat in https://github.com/camunda/infra-global-github-actions/pull/704
* chore(deps): update pre-commit hooks to v43.218.0 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/711
* chore(deps): update pre-commit hooks to v43.220.0 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/713
* chore(deps): update actions/setup-python action to v6 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/712
* feat: add renovate-pr-maintainer action by @clementnero in https://github.com/camunda/infra-global-github-actions/pull/710
* feat: resolve vuln-gate base to nearest snapshotted ancestor by @szpraat in https://github.com/camunda/infra-global-github-actions/pull/715
* feat(renovate-pr-maintainer): faster, safer, and tunable PR maintenance by @clementnero in https://github.com/camunda/infra-global-github-actions/pull/714
* ci: make renovate-pr-maintainer releasable by release-please by @clementnero in https://github.com/camunda/infra-global-github-actions/pull/716
* feat(renovate-pr-maintainer): link PRs and report per-run outcome in summary by @clementnero in https://github.com/camunda/infra-global-github-actions/pull/718
* feat(renovate-pr-maintainer): add require-up-to-date-strategy and surface merge blockers by @clementnero in https://github.com/camunda/infra-global-github-actions/pull/719
* chore(deps): update dependency fossas/fossa-cli to v3.17.11 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/720
* chore(deps): update quay.io/argoproj/argocd docker tag to v3.4.4 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/721
* chore(deps): update pre-commit hooks to v43.227.0 by @renovate[bot] in https://github.com/camunda/infra-global-github-actions/pull/722


**Full Changelog**: https://github.com/camunda/infra-global-github-actions/compare/yq-yaml-processor-1.0.3...renovate-pr-maintainer-1.0.0
