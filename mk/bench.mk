# Benchmarks: the installed Git for Windows against Shuttlecraft and the SDK's stock git.

##@ bench

# Git for Windows to compare against, and the repo and run count for `bench`.
INSTALLED  ?= C:/Program Files/Git
BENCH_REPO ?= $(SRC)/git
# N=5 is short for BENCH_RUNS=5.
BENCH_RUNS ?= $(or $(N),20)
# The big repo for bench-status (UnrealEngine: ~204k tracked files, on exFAT).
STATUS_REPO ?= H:/ws/UnrealEngine
# Each git reads its own etc/gitconfig, and the SDK's has no core.fscache: set it for all of them.
BENCH_GITOPTS ?= -c core.fscache=true

# Results: every case is appended to results.csv (history), every run gets a report-*.md.
# Not in out/, so `make clean` keeps them.
BENCH_DIR ?= $(CURDIR)/bench
BENCH_CSV := $(BENCH_DIR)/results.csv
# One id per make invocation, the same for all cases of a run (evaluated once, on first use).
RUN_ID = $(eval RUN_ID := $(shell Get-Date -Format yyyy-MM-dd_HHmmss))$(RUN_ID)
# W=100 is short for GLOW_WIDTH=100.
GLOW_WIDTH ?= $(or $(W),115)

# $(call time,label,exe,args): one warm-up run, then run exe BENCH_RUNS times, print the total and
# the time per run, and append a row to BENCH_CSV.
time = New-Item -ItemType Directory -Force '$(BENCH_DIR)' | Out-Null; & '$(2)' $(3) | Out-Null; $$t = Measure-Command { 1..$(BENCH_RUNS) | ForEach-Object { & '$(2)' $(3) | Out-Null } }; $$ms = $$t.TotalMilliseconds; '{0,7:N0} ms {1,6:N1} ms/run {2}' -f $$ms, ($$ms / $(BENCH_RUNS)), '$(1)'; [pscustomobject]@{ run = '$(RUN_ID)'; target = '$@'; case = '$(1)'.Trim() -replace '\s+', ' '; runs = $(BENCH_RUNS); total_ms = [int]$$ms; ms_per_run = [math]::Round($$ms / $(BENCH_RUNS), 1); version = (& '$(2)' --version | Select-Object -First 1); repo = '$(BENCH_REPO)'; exe = '$(2)' } | Export-Csv -Append -NoTypeInformation -Path '$(BENCH_CSV)'

# Write the report of the run, print where the data went, and render the newest report.
define bench-report
@& '$(CURDIR)/scripts/bench-report.ps1' -Csv '$(BENCH_CSV)' -Run '$(RUN_ID)' -Target '$@' -Baseline '$(INSTALLED)' -Options '$(REPORT_OPTIONS)'
@glow (Get-ChildItem '$(BENCH_DIR)/report-*.md' | Sort-Object LastWriteTime | Select-Object -Last 1).FullName -w $(GLOW_WIDTH)
endef

# git status with the real git.exe of each (not the cmd/ wrapper): installed (mingw64), the SDK's
# stock build and Shuttlecraft's (both ucrt64), so a difference is the build or the git version.
define status-cases
@$(call time,official,$(INSTALLED)/mingw64/bin/git.exe,-C '$(BENCH_REPO)' $(BENCH_GITOPTS) -c core.fsmonitor=false status)
@$(call time,sdk     ,$(SDK)/ucrt64/bin/git.exe,-C '$(BENCH_REPO)' $(BENCH_GITOPTS) -c core.fsmonitor=false status)
@$(call time,native  ,$(SHUTTLE)/ucrt64/bin/git.exe,-C '$(BENCH_REPO)' $(BENCH_GITOPTS) -c core.fsmonitor=false status)
@$(call time,fsmonitor official,$(INSTALLED)/mingw64/bin/git.exe,-C '$(BENCH_REPO)' $(BENCH_GITOPTS) -c core.fsmonitor=true status)
@$(call time,fsmonitor sdk     ,$(SDK)/ucrt64/bin/git.exe,-C '$(BENCH_REPO)' $(BENCH_GITOPTS) -c core.fsmonitor=true status)
@$(call time,fsmonitor native  ,$(SHUTTLE)/ucrt64/bin/git.exe,-C '$(BENCH_REPO)' $(BENCH_GITOPTS) -c core.fsmonitor=true status)
endef

bench: ## time bash -c true and git status (BENCH_RUNS each) in the installed Git and Shuttlecraft
	@$(call time,official     bash -c true,$(INSTALLED)/usr/bin/bash.exe,-c true)
	@$(call time,shuttlecraft bash -c true,$(SHUTTLE)/usr/bin/bash.exe,-c true)
	@$(call time,official     git status,$(INSTALLED)/cmd/git.exe,-C '$(BENCH_REPO)' status)
	@$(call time,shuttlecraft git status,$(SHUTTLE)/cmd/git.exe,-C '$(BENCH_REPO)' status)
	$(bench-report)

bench-git: ## time git status (BENCH_RUNS each) for installed, SDK stock and native git, fsmonitor off and on
	$(status-cases)
	$(bench-report)

bench-status: BENCH_REPO = $(STATUS_REPO)
bench-status: ## time git status like bench-git, on the big repo STATUS_REPO
	$(status-cases)
	$(bench-report)

# The git options the status cases ran with, for the report header.
bench-git bench-status: REPORT_OPTIONS = $(BENCH_GITOPTS); core.fsmonitor false, then true

# Reports behind a README claim are kept: bench/published is tracked, report-*.md is scratch.
bench-publish: ## copy the newest bench report to bench/published/<date>-<target>.md (tracked)
	@$$f = Get-ChildItem '$(BENCH_DIR)/report-*.md' | Sort-Object LastWriteTime | Select-Object -Last 1; if (-not $$f) { Write-Error 'no bench report yet, run a bench target'; exit 1 }; if ($$f.Name -notmatch '^report-(\d{4}-\d\d-\d\d)_\d+-(.+)\.md$$') { Write-Error ('unexpected report name ' + $$f.Name); exit 1 }; $$to = '$(BENCH_DIR)/published/' + $$Matches[1] + '-' + $$Matches[2] + '.md'; New-Item -ItemType Directory -Force '$(BENCH_DIR)/published' | Out-Null; Copy-Item $$f.FullName $$to; 'copied ' + $$to

.PHONY: bench bench-git bench-status bench-publish
