.DEFAULT_GOAL := help
.PHONY: help bootstrap gen watch analyze format test test-live ci run-dev run-staging run-prod lucide-icons \
        test-tools \
        build-apk-dev build-apk-staging build-apk-prod build-ios-dev build-ipa-dev \
        upload-ipa-dev build-apk-dev-release distribute-apk-dev build-ipa-staging \
        upload-ipa-staging build-apk-staging-release distribute-apk-staging ios-flavors \
        ios-pods icons clean

# Flutter se invoca siempre a traves de fvm para respetar el pin de .fvmrc.
FLUTTER := fvm flutter
DART := fvm dart

# Version del pubspec (p. ej. 0.2.0+11). Nombra la carpeta de cada entrega.
APP_VERSION := $(shell sed -n 's/^version: *//p' pubspec.yaml)

# Cada entrega a QA guarda su APK y sus simbolos fuera del repo: build/ se
# borra con `make clean`, y sin los simbolos de esa build exacta los stack
# traces ofuscados no se pueden leer. Los simbolos van en una carpeta por
# flavor: dev y staging salen del mismo commit, pero cada config compila otro
# binario, y los simbolos de uno no sirven para el otro. En Android,
# symbols/<flavor> guarda tambien el mapping.txt de R8, que hace falta para leer
# los stack traces de Kotlin/Java (las clases salen renombradas).
RELEASES_DIR ?= ../releases/app-contribuyente-mobile
RELEASE_DIR := $(RELEASES_DIR)/v$(APP_VERSION)
RELEASE_DIR_ABS := $(abspath $(RELEASE_DIR))

# Los APK release se compilan desde una copia del arbol de trabajo en una ruta
# neutra (SEG-MOV-010-01 del pentest de 2026-11). libapp.so lleva la ruta
# absoluta de .dart_tool/flutter_build/dart_plugin_registrant.dart, y desde el
# repo esa ruta trae el usuario de la maquina y el nombre del proveedor. Flutter
# 3.47 no tiene forma de quitarla: el plugin de Gradle lee `filesystem-roots`
# pero nunca se lo pasa a `flutter assemble`. Se copia el arbol de trabajo (no un
# clon de git) para compilar exactamente lo mismo que antes, config/*.json
# incluido; quedan fuera las salidas de build, que se regeneran alla. La firma no
# cambia: storeFile en key.properties es una ruta absoluta. Dos builds a la vez
# pisarian la misma copia. iOS todavia compila desde el repo.
#
# La copia lleva config/*.json (el secreto HMAC) y android/key.properties (las
# claves del keystore), y /private/tmp lo puede escribir cualquier usuario. Por
# eso la raiz se crea con umask 077 y queda en 0700, y el build se corta si es
# un symlink o si es de otro usuario: alguien pudo crearla antes para leer la
# copia o meter codigo en el build. Basta con la raiz: sin permiso de paso por
# ella nadie llega a lo de adentro. rsync conserva los permisos del repo; el de
# macOS (openrsync) ignora --chmod. No va en $HOME porque esa ruta, con el
# usuario, es justo lo que no tiene que llegar al binario. Con ?= porque Linux no
# tiene /private: el CI pasa NEUTRAL_BUILD_ROOT=/tmp/seniatapp-build.
NEUTRAL_BUILD_ROOT ?= /private/tmp/seniatapp-build
NEUTRAL_BUILD_DIR := $(NEUTRAL_BUILD_ROOT)/app
sync_neutral = umask 077 && mkdir -p $(NEUTRAL_BUILD_DIR) \
	&& { test ! -L $(NEUTRAL_BUILD_ROOT) && test -O $(NEUTRAL_BUILD_ROOT) \
		&& test ! -L $(NEUTRAL_BUILD_DIR) && test -O $(NEUTRAL_BUILD_DIR) \
		|| { echo "$(NEUTRAL_BUILD_ROOT) es un symlink o no es tuyo: no se compila ahi."; \
			exit 1; }; } \
	&& chmod 700 $(NEUTRAL_BUILD_ROOT) \
	&& rsync -a --delete \
	--exclude '/build/' --exclude '/.dart_tool/' --exclude '/.git/' \
	--exclude '/android/.gradle/' --exclude '/android/app/.cxx/' \
	--exclude '/ios/Pods/' --exclude '/ios/.symlinks/' \
	./ $(NEUTRAL_BUILD_DIR)/

# Distribucion del APK de QA. Se evalua recien al usarse (`=` y no `:=`) para
# no leer el JSON en cada `make`.
FIREBASE_DEV_PROJECT := app-contribuyente-dev
FIREBASE_STAGING_PROJECT := app-contribuyente-staging
FIREBASE_QA_GROUPS ?= qa
firebase_android_app = $(shell python3 -c "import json; \
	c = json.load(open('android/app/src/$(1)/google-services.json'))['client']; \
	print(c[0]['client_info']['mobilesdk_app_id'])")

# Revisa el binario de cada entrega antes de dejarlo como entregable y otra vez
# antes de subirlo (SEG-APP-009-02 y SEG-APP-005-04 del pentest de 2026-11):
# textos demo o de solo dev, artefactos de depuracion, paquete/bundle y version
# del flavor, API de su ambiente, componentes exportados, firma debug y, en
# Android, que cada dex haya pasado por R8 y que el mapping.txt guardado sea el
# de ese APK (SEG-APP-008-02). Deja el informe en <artefacto>.check.txt y corta
# si hay un error. La segunda pasada,
# en los targets de subida, es el ultimo punto antes de que el binario salga de
# la maquina: atrapa un APK de otro flavor copiado a mano en ese lugar.
CHECK_ARTIFACT = python3 tool/check_release_artifact.py --version "$(APP_VERSION)"

# El gem xcodeproj viene dentro de CocoaPods; no se instala aparte.
COCOAPODS_GEMS := /opt/homebrew/Cellar/cocoapods/1.17.0/libexec

help: ## Lista los targets disponibles
	@grep -hE '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) \
		| awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-22s\033[0m %s\n", $$1, $$2}'

# Los config se crean desde el ejemplo, pero con FLAVOR y USE_FAKE_AUTH ya
# corregidos: copiarlos tal cual dejaba a prod.json diciendo "FLAVOR": "dev",
# que es una incoherencia entre lo que reporta AppConfig y el flavor nativo.
# La API_BASE_URL no se puede adivinar, y por eso el aviso.
bootstrap: ## Prepara el proyecto recien clonado (config, dependencias, codegen, hooks)
	@for flavor in dev staging prod; do \
		if [ ! -f config/$$flavor.json ]; then \
			python3 -c "import json, pathlib; \
				d = json.loads(pathlib.Path('config/dev.example.json').read_text()); \
				d['FLAVOR'] = '$$flavor'; \
				d['USE_FAKE_AUTH'] = ('$$flavor' == 'dev'); \
				pathlib.Path('config/$$flavor.json').write_text(json.dumps(d, indent=2) + chr(10))"; \
			if [ "$$flavor" != "dev" ]; then \
				echo "config/$$flavor.json creado: API_BASE_URL apunta a dev, corregila antes de usarlo"; \
			fi; \
		fi; \
	done
	$(FLUTTER) pub get
	@$(MAKE) gen
	@if command -v lefthook >/dev/null 2>&1; then \
		lefthook install; \
	else \
		echo "lefthook no esta instalado: los hooks de git no quedaron activos."; \
		echo "Instalalo con 'brew install lefthook' y volve a correr 'make bootstrap'."; \
	fi

gen: ## Regenera el codigo (freezed, json_serializable, retrofit, riverpod)
	$(DART) run build_runner build

# Nota: build_runner 2.15 elimino --delete-conflicting-outputs; pasarlo solo
# produce un warning. Si un generado queda huerfano, borralo o usa `make clean`.
watch: ## Igual que gen, pero en modo watch
	$(DART) run build_runner watch

analyze: ## Corre el analizador estatico (debe dar 0 issues)
	$(FLUTTER) analyze

format: ## Formatea lib/ y test/
	$(DART) format lib test

ci: ## Corre localmente lo mismo que el CI (.gitlab-ci.yml), salvo la comparacion del codigo generado
	$(DART) format --set-exit-if-changed lib test
	$(FLUTTER) analyze
	@$(MAKE) test-tools
	@$(MAKE) test
	@$(MAKE) build-apk-dev

test: ## Corre los tests (TEST_ARGS: argumentos extra, p. ej. los archivos de una parte en CI)
	$(FLUTTER) test --exclude-tags live $(TEST_ARGS)

test-tools: ## Corre los tests de los scripts de tool/ (Python, solo stdlib)
	python3 -m unittest discover -s tool -p 'test_*.py'

test-live: ## Corre los tests contra el backend de dev (necesita red)
	@# Se inyecta config/dev.json porque estos tests usan la URL real y las
	@# credenciales de firma HMAC. Sin esto, AppConfig llega vacio y el fallo
	@# parece del backend cuando en realidad falta la configuracion.
	$(FLUTTER) test --tags live test/live \
		--dart-define-from-file config/dev.json

run-dev: ## Corre el flavor dev
	$(FLUTTER) run --flavor dev -t lib/main_dev.dart \
		--dart-define-from-file config/dev.json

run-staging: ## Corre el flavor staging
	$(FLUTTER) run --flavor staging -t lib/main_staging.dart \
		--dart-define-from-file config/staging.json

run-prod: ## Corre el flavor prod
	$(FLUTTER) run --flavor prod -t lib/main_prod.dart \
		--dart-define-from-file config/prod.json

build-apk-dev: ## APK debug del flavor dev
	$(FLUTTER) build apk --debug --flavor dev -t lib/main_dev.dart \
		--dart-define-from-file config/dev.json

# --extra-gen-snapshot-options=--strip: sin eso, Flutter avisa que el .so queda
# con informacion DWARF sin ofuscar, lo que debilita el --obfuscate. Los archivos
# de build/symbols/ siguen teniendo su debug_info, asi que `flutter symbolize`
# sigue funcionando: se quita el DWARF del APK, no del mapa de simbolos.
build-apk-staging: ## APK release del flavor staging, ofuscado
	$(FLUTTER) build apk --release --flavor staging -t lib/main_staging.dart \
		--dart-define-from-file config/staging.json \
		--obfuscate --split-debug-info=build/symbols \
		--extra-gen-snapshot-options=--strip

# Sale de la ruta neutra (ver NEUTRAL_BUILD_DIR); el APK y los simbolos vuelven
# a build/ de este repo, donde estaban antes.
build-apk-prod: ## APK release del flavor prod, ofuscado
	@$(sync_neutral)
	cd $(NEUTRAL_BUILD_DIR) && $(FLUTTER) build apk --release --flavor prod \
		-t lib/main_prod.dart --dart-define-from-file config/prod.json \
		--obfuscate --split-debug-info="$(CURDIR)/build/symbols" \
		--extra-gen-snapshot-options=--strip
	@mkdir -p build/app/outputs/flutter-apk
	cp $(NEUTRAL_BUILD_DIR)/build/app/outputs/flutter-apk/app-prod-release.apk \
		build/app/outputs/flutter-apk/app-prod-release.apk
	cp $(NEUTRAL_BUILD_DIR)/build/app/outputs/mapping/prodRelease/mapping.txt \
		build/symbols/mapping.txt

build-ios-dev: ## Build de iOS para simulador, flavor dev
	$(FLUTTER) build ios --debug --simulator --no-codesign --flavor dev \
		-t lib/main_dev.dart --dart-define-from-file config/dev.json

# Las entregas a QA salen de aca y no de Xcode: un Archive hecho desde Xcode
# usa el Generated.xcconfig del ultimo comando de Flutter, que puede traer otra
# version u otro config (el de una demo, por ejemplo). Antes de compilar,
# tool/check_qa_config.py corta si el config trae login falso, modo demo o le
# falta algo que AppConfig exige al arrancar.
#
# El archive se copia junto al IPA porque el build del otro flavor pisa
# build/ios/archive/, y es el archive lo que sube upload-ipa-<flavor>.
build-ipa-dev: ## Archive e IPA release del flavor dev para TestFlight, ofuscado
	@python3 tool/check_qa_config.py dev
	@mkdir -p "$(RELEASE_DIR)"
	$(FLUTTER) build ipa --release --flavor dev -t lib/main_dev.dart \
		--dart-define-from-file config/dev.json \
		--obfuscate --split-debug-info="$(RELEASE_DIR)/symbols/dev"
	cp build/ios/ipa/*.ipa "$(RELEASE_DIR)/SeniatApp-dev-v$(APP_VERSION).ipa"
	rm -rf "$(RELEASE_DIR)/SeniatApp-dev-v$(APP_VERSION).xcarchive"
	cp -R build/ios/archive/Runner.xcarchive \
		"$(RELEASE_DIR)/SeniatApp-dev-v$(APP_VERSION).xcarchive"
	@$(CHECK_ARTIFACT) --flavor dev "$(RELEASE_DIR)/SeniatApp-dev-v$(APP_VERSION).xcarchive"

# Sube a TestFlight el archive que dejo build-ipa-<flavor>, con la cuenta de
# Xcode, en vez de hacerlo desde el Organizer, donde los archives de dev y de
# staging se llaman igual ("SeniatApp X.Y.Z (N)") y es facil subir el otro. Si
# ese build ya esta en App Store Connect, Apple lo rechaza y no se pisa nada.
# Los "Upload Symbols Failed" de bcssdk y MegaMatcherIdClient son esperables:
# esos frameworks vienen compilados sin dSYM.
upload-ipa-dev: ## Sube a TestFlight el archive de dev de esta version
	@test -d "$(RELEASE_DIR)/SeniatApp-dev-v$(APP_VERSION).xcarchive" || { \
		echo "Falta el archive de v$(APP_VERSION): corre make build-ipa-dev."; exit 1; }
	@$(CHECK_ARTIFACT) --flavor dev "$(RELEASE_DIR)/SeniatApp-dev-v$(APP_VERSION).xcarchive"
	xcodebuild -exportArchive \
		-archivePath "$(RELEASE_DIR)/SeniatApp-dev-v$(APP_VERSION).xcarchive" \
		-exportOptionsPlist ios/ExportOptions-upload.plist \
		-exportPath build/ios/upload/dev -allowProvisioningUpdates

# Sin key.properties Gradle firma el release con la clave debug sin avisar, y
# ese APK no se puede actualizar despues con uno firmado con la upload key.
build-apk-dev-release: ## APK release del flavor dev para QA, firmado y ofuscado
	@python3 tool/check_qa_config.py dev
	@test -f android/key.properties || { \
		echo "Falta android/key.properties: el APK saldria firmado con la clave debug."; \
		exit 1; }
	@mkdir -p "$(RELEASE_DIR)"
	@$(sync_neutral)
	cd $(NEUTRAL_BUILD_DIR) && $(FLUTTER) build apk --release --flavor dev \
		-t lib/main_dev.dart --dart-define-from-file config/dev.json \
		--obfuscate --split-debug-info="$(RELEASE_DIR_ABS)/symbols/dev" \
		--extra-gen-snapshot-options=--strip
	cp $(NEUTRAL_BUILD_DIR)/build/app/outputs/flutter-apk/app-dev-release.apk \
		"$(RELEASE_DIR)/SeniatApp-dev-v$(APP_VERSION).apk"
	cp $(NEUTRAL_BUILD_DIR)/build/app/outputs/mapping/devRelease/mapping.txt \
		"$(RELEASE_DIR)/symbols/dev/mapping.txt"
	@$(CHECK_ARTIFACT) --flavor dev --mapping "$(RELEASE_DIR)/symbols/dev/mapping.txt" \
		"$(RELEASE_DIR)/SeniatApp-dev-v$(APP_VERSION).apk"

# QA recibe el APK por Firebase App Distribution, no por chat. El id de la app
# sale de google-services.json para no tenerlo repetido, y las notas son el
# mensaje para QA que la skill release deja en la carpeta de la entrega.
distribute-apk-dev: ## Sube el APK de QA de esta version a Firebase App Distribution
	@command -v firebase >/dev/null || { \
		echo "Falta la Firebase CLI: npm install -g firebase-tools"; exit 1; }
	@test -f "$(RELEASE_DIR)/SeniatApp-dev-v$(APP_VERSION).apk" || { \
		echo "Falta el APK de v$(APP_VERSION): corre make build-apk-dev-release."; \
		exit 1; }
	@test -f "$(RELEASE_DIR)/notas-qa.txt" || { \
		echo "Falta $(RELEASE_DIR)/notas-qa.txt con las notas para QA."; exit 1; }
	@$(CHECK_ARTIFACT) --flavor dev --mapping "$(RELEASE_DIR)/symbols/dev/mapping.txt" \
		"$(RELEASE_DIR)/SeniatApp-dev-v$(APP_VERSION).apk"
	firebase appdistribution:distribute \
		"$(RELEASE_DIR)/SeniatApp-dev-v$(APP_VERSION).apk" \
		--app "$(call firebase_android_app,dev)" \
		--groups "$(FIREBASE_QA_GROUPS)" \
		--release-notes-file "$(RELEASE_DIR)/notas-qa.txt" \
		--project $(FIREBASE_DEV_PROJECT)

# Staging apunta al servidor de QA de SENIAT (apiq), que solo responde desde
# Venezuela o la VPN. Es una app aparte en App Store Connect y en Firebase
# (app-contribuyente-staging), con sus propias notas: notas-qa-staging.txt.
build-ipa-staging: ## Archive e IPA release del flavor staging para TestFlight, ofuscado
	@python3 tool/check_qa_config.py staging
	@mkdir -p "$(RELEASE_DIR)"
	$(FLUTTER) build ipa --release --flavor staging -t lib/main_staging.dart \
		--dart-define-from-file config/staging.json \
		--obfuscate --split-debug-info="$(RELEASE_DIR)/symbols/staging"
	cp build/ios/ipa/*.ipa "$(RELEASE_DIR)/SeniatApp-staging-v$(APP_VERSION).ipa"
	rm -rf "$(RELEASE_DIR)/SeniatApp-staging-v$(APP_VERSION).xcarchive"
	cp -R build/ios/archive/Runner.xcarchive \
		"$(RELEASE_DIR)/SeniatApp-staging-v$(APP_VERSION).xcarchive"
	@$(CHECK_ARTIFACT) --flavor staging "$(RELEASE_DIR)/SeniatApp-staging-v$(APP_VERSION).xcarchive"

upload-ipa-staging: ## Sube a TestFlight el archive de staging de esta version
	@test -d "$(RELEASE_DIR)/SeniatApp-staging-v$(APP_VERSION).xcarchive" || { \
		echo "Falta el archive de v$(APP_VERSION): corre make build-ipa-staging."; exit 1; }
	@$(CHECK_ARTIFACT) --flavor staging "$(RELEASE_DIR)/SeniatApp-staging-v$(APP_VERSION).xcarchive"
	xcodebuild -exportArchive \
		-archivePath "$(RELEASE_DIR)/SeniatApp-staging-v$(APP_VERSION).xcarchive" \
		-exportOptionsPlist ios/ExportOptions-upload.plist \
		-exportPath build/ios/upload/staging -allowProvisioningUpdates

build-apk-staging-release: ## APK release del flavor staging para QA, firmado y ofuscado
	@python3 tool/check_qa_config.py staging
	@test -f android/key.properties || { \
		echo "Falta android/key.properties: el APK saldria firmado con la clave debug."; \
		exit 1; }
	@mkdir -p "$(RELEASE_DIR)"
	@$(sync_neutral)
	cd $(NEUTRAL_BUILD_DIR) && $(FLUTTER) build apk --release --flavor staging \
		-t lib/main_staging.dart --dart-define-from-file config/staging.json \
		--obfuscate --split-debug-info="$(RELEASE_DIR_ABS)/symbols/staging" \
		--extra-gen-snapshot-options=--strip
	cp $(NEUTRAL_BUILD_DIR)/build/app/outputs/flutter-apk/app-staging-release.apk \
		"$(RELEASE_DIR)/SeniatApp-staging-v$(APP_VERSION).apk"
	cp $(NEUTRAL_BUILD_DIR)/build/app/outputs/mapping/stagingRelease/mapping.txt \
		"$(RELEASE_DIR)/symbols/staging/mapping.txt"
	@$(CHECK_ARTIFACT) --flavor staging --mapping "$(RELEASE_DIR)/symbols/staging/mapping.txt" \
		"$(RELEASE_DIR)/SeniatApp-staging-v$(APP_VERSION).apk"

distribute-apk-staging: ## Sube el APK de staging de esta version a Firebase App Distribution
	@command -v firebase >/dev/null || { \
		echo "Falta la Firebase CLI: npm install -g firebase-tools"; exit 1; }
	@test -f "$(RELEASE_DIR)/SeniatApp-staging-v$(APP_VERSION).apk" || { \
		echo "Falta el APK de v$(APP_VERSION): corre make build-apk-staging-release."; \
		exit 1; }
	@test -f "$(RELEASE_DIR)/notas-qa-staging.txt" || { \
		echo "Falta $(RELEASE_DIR)/notas-qa-staging.txt con las notas para QA."; exit 1; }
	@$(CHECK_ARTIFACT) --flavor staging --mapping "$(RELEASE_DIR)/symbols/staging/mapping.txt" \
		"$(RELEASE_DIR)/SeniatApp-staging-v$(APP_VERSION).apk"
	firebase appdistribution:distribute \
		"$(RELEASE_DIR)/SeniatApp-staging-v$(APP_VERSION).apk" \
		--app "$(call firebase_android_app,staging)" \
		--groups "$(FIREBASE_QA_GROUPS)" \
		--release-notes-file "$(RELEASE_DIR)/notas-qa-staging.txt" \
		--project $(FIREBASE_STAGING_PROJECT)

icons: ## Instala los iconos de app de Android e iOS desde el paquete del disenador
	./tool/app_icons.sh

lucide-icons: ## Regenera los iconos Lucide de la app (tool/lucide_icons.txt)
	python3 tool/lucide_icons.py
	$(DART) format lib/core/theme/lucide_icons.g.dart

ios-flavors: ## Reaplica las configurations y schemes de flavors en Runner.xcodeproj
	GEM_HOME=$(COCOAPODS_GEMS) ruby tool/ios_flavors.rb

ios-pods: ## Instala el plugin BCS y su SDK nativo en iOS
	$(FLUTTER) pub get
	cd ios && pod install --no-repo-update

clean: ## Limpia artefactos de build
	$(FLUTTER) clean
