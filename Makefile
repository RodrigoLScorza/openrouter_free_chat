ENV_FILE ?= .env
DEFINES := --dart-define-from-file=$(ENV_FILE)
RELEASE_FLAGS := --obfuscate --split-debug-info=debug-info

.PHONY: check-env run test analyze apk appbundle ios macos

check-env:
	@test -f $(ENV_FILE) || (echo "Arquivo $(ENV_FILE) não encontrado. Rode: cp .env.example .env" && exit 1)

run: check-env
	flutter run $(DEFINES)

test:
	flutter test

analyze:
	flutter analyze

apk: check-env
	flutter build apk --release $(DEFINES) $(RELEASE_FLAGS)

appbundle: check-env
	flutter build appbundle --release $(DEFINES) $(RELEASE_FLAGS)

ios: check-env
	flutter build ipa --release $(DEFINES) $(RELEASE_FLAGS)

macos: check-env
	flutter build macos --release $(DEFINES) $(RELEASE_FLAGS)
