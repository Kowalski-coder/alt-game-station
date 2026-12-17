PROJECT := alt-handheld
ISO      ?= out/$(PROJECT).iso
SPEC     ?= kernel-cachyos-deckify.spec
LOGDIR   := build-logs
IMAGE    ?= docker.io/alt:sisyphus
# Быстрое зеркало Sisyphus. В образе alt:sisyphus внешние зеркала
# закомментированы, остаётся медленный ftp.altlinux.org — update не успевает.
MIRROR   ?= http://mirror.yandex.ru/altlinux
UPD_TIMEOUT ?= 300

.PHONY: help test-build test-build-quick clean

help:
	@echo "make test-build-quick        — спек + BuildRequires, БЕЗ скачивания исходников"
	@echo "make test-build              — полная сборка rpm в контейнере ALT"
	@echo "make test-build SPEC=x.spec"
	@echo "make test-build MIRROR=http://other/mirror"
	@echo "make clean                   — удалить build-logs/ и out/"

$(LOGDIR):
	mkdir -p $(LOGDIR)

test-build-quick: | $(LOGDIR)
	@echo "== test-build-quick: $(SPEC) (mirror: $(MIRROR)) =="
	@rm -f $(LOGDIR)/$(SPEC).quick.log
	podman run --rm \
		-v "$(CURDIR):/src:z" \
		-w /src \
		-e MIRROR='$(MIRROR)' \
		-e UPD_TIMEOUT='$(UPD_TIMEOUT)' \
		-e SPEC='$(SPEC)' \
		$(IMAGE) sh /src/scripts/test-build-quick.sh \
		2>&1 | tee $(LOGDIR)/$(SPEC).quick.log
	@echo "== test-build-quick: лог -> $(LOGDIR)/$(SPEC).quick.log =="

test-build: | $(LOGDIR)
	@echo "== test-build: $(SPEC) (mirror: $(MIRROR)) =="
	@rm -f $(LOGDIR)/$(SPEC).log
	podman run --rm \
		-v "$(CURDIR):/src:z" \
		-w /src \
		-e MIRROR='$(MIRROR)' \
		-e UPD_TIMEOUT='$(UPD_TIMEOUT)' \
		-e SPEC='$(SPEC)' \
		$(IMAGE) sh /src/scripts/test-build.sh \
		2>&1 | tee $(LOGDIR)/$(SPEC).log
	@echo "== test-build: лог -> $(LOGDIR)/$(SPEC).log =="

clean:
	rm -rf $(LOGDIR) out
