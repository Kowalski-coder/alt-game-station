# ALT Handheld — образ для портативных консолей
# Копируется в <mkimage-profiles>/conf.d/handheld.mk
# Сборка: make handheld.iso

ifeq (distro,$(IMAGE_CLASS))

distro/handheld: distro/.regular-desktop mixin/a11y-install +nm +systemd \
	mixin/regular-kde use/live-install/oem
	@$(call set,RELNAME,ALT Handheld)
	@$(call add,THE_PACKAGES,gamescope gamescope-session-plus gamescope-session-steam)
	@$(call add,THE_PACKAGES,i586-steam.32bit steam-devices steamtinkerlaunch)
	@$(call add,THE_PACKAGES,maliit-keyboard gptokeyb-handheld-control mangohud)
	@$(call add,THE_PACKAGES,konsole evtest)
	@$(call set,SYSLINUX_DEFAULT,live)
	@$(call set,GRUB_DEFAULT,live)

endif
