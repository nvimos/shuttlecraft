# The Dev Drive this machine builds on: H: is exFAT (no hard links: git-gui's install and
# release.sh need them) and C: is too small, so the SDK and the build output live on a Dev Drive
# in a VHDX file on H:. Not needed on a machine with room on an NTFS drive.

##@ disk

DEV    ?= D
VHDX   ?= H:/vhd/devdrive.vhdx
DEV_GB ?= 64
devdrive = pwsh.exe -NoProfile -File '$(CURDIR)/scripts/devdrive.ps1' -Path '$(VHDX)' -Letter $(DEV) -SizeGB $(DEV_GB)

devdrive: ## create the Dev Drive VHDX and mount it as DEV (one UAC prompt)
	$(devdrive) -Action create

mount: ## attach the Dev Drive again (needed after every reboot; one UAC prompt)
	$(devdrive) -Action mount

unmount: ## detach the Dev Drive
	$(devdrive) -Action unmount

remove-old: ## delete the old exFAT copies H:/ws/git-sdk-64 and H:/ws/git-rebuild (asks first)
	@if ('$(CURDIR)' -like 'H:*') { Write-Error 'run this from the Dev Drive copy'; exit 1 }
	@if ((Read-Host 'delete H:/ws/git-sdk-64 and H:/ws/git-rebuild? [y/N]') -eq 'y') { Remove-Item -Recurse -Force 'H:/ws/git-sdk-64', 'H:/ws/git-rebuild'; 'removed H:/ws/git-sdk-64'; 'removed H:/ws/git-rebuild' }

.PHONY: devdrive mount unmount remove-old
