# frozen_string_literal: true

# Configura los flavors de iOS en Runner.xcodeproj de forma reproducible.
#
# Por que un script y no clicks en Xcode: el project.pbxproj es un archivo generado,
# enorme y con IDs opacos. Editarlo a mano en Xcode hace que el diff sea imposible de
# revisar y que nadie pueda reconstruir el estado. Este script es la fuente de verdad:
# es idempotente, se puede correr de nuevo despues de un `flutter create` o de una
# migracion de Xcode, y deja el proyecto siempre en el mismo estado.
#
# Uso (el gem xcodeproj viene dentro de CocoaPods, no hace falta instalarlo aparte):
#
#   make ios-flavors
#
# o directamente:
#
#   GEM_HOME=/opt/homebrew/Cellar/cocoapods/1.17.0/libexec ruby tool/ios_flavors.rb
#
# Que hace:
#   1. Crea las build configurations <Debug|Release|Profile>-<flavor>. Ese formato de
#      nombre no es decorativo: es el que el tooling de Flutter busca cuando se pasa
#      --flavor, y si no coincide el build falla.
#   2. Setea PRODUCT_BUNDLE_IDENTIFIER y DISPLAY_NAME por flavor, para que las tres
#      builds se instalen a la vez con nombres distintos.
#   3. Crea un scheme compartido por flavor, clonando el de Runner para no perder la
#      pre-action que prepara el framework de Flutter.
#   4. Setea APP_FLAVOR por configuration y agrega la fase que copia el
#      GoogleService-Info.plist del flavor (ios/config/<flavor>/) dentro del .app.

require 'xcodeproj'
require 'fileutils'

PROJECT_PATH = 'ios/Runner.xcodeproj'
SCHEMES_DIR = File.join(PROJECT_PATH, 'xcshareddata', 'xcschemes')
BASE_BUNDLE_ID = 'com.dlink.seniat'
MODES = %w[Debug Release Profile].freeze

# Identidad visible de cada flavor. prod no lleva sufijo: usa el bundle id base.
FLAVORS = {
  'dev' => { suffix: '.dev', display_name: 'SeniatApp' },
  'staging' => { suffix: '.staging', display_name: 'SeniatApp' },
  'prod' => { suffix: '', display_name: 'SeniatApp' }
}.freeze

FLAVOR_CONFIG_PATTERN = /\A(#{MODES.join('|')})-(#{FLAVORS.keys.join('|')})\z/

project = Xcodeproj::Project.open(PROJECT_PATH)

# Copia profunda: build_settings puede contener arrays (OTHER_LDFLAGS y similares) y
# un dup superficial los dejaria compartidos entre configurations.
def deep_copy(settings)
  Marshal.load(Marshal.dump(settings))
end

# Borra las configurations de flavor que existan antes de recrearlas. Sin esto, correr
# el script dos veces dejaria duplicados o settings viejos sobrevivientes.
def purge_flavor_configs(owner)
  owner.build_configuration_list.build_configurations.dup.each do |config|
    next unless config.name =~ FLAVOR_CONFIG_PATTERN

    owner.build_configuration_list.build_configurations.delete(config)
    config.remove_from_project
  end
end

# `owner` puede ser el proyecto o un target: el proyecto no responde a #project.
def project_of(owner)
  owner.is_a?(Xcodeproj::Project) ? owner : owner.project
end

def clone_config(owner, mode, new_name)
  source = owner.build_configuration_list.build_configurations.find { |c| c.name == mode }
  raise "No existe la configuration base '#{mode}' en #{owner}" if source.nil?

  config = project_of(owner).new(Xcodeproj::Project::Object::XCBuildConfiguration)
  config.name = new_name
  config.base_configuration_reference = source.base_configuration_reference
  config.build_settings = deep_copy(source.build_settings)
  owner.build_configuration_list.build_configurations << config
  config
end

runner = project.targets.find { |t| t.name == 'Runner' }
tests = project.targets.find { |t| t.name == 'RunnerTests' }
raise 'No se encontro el target Runner' if runner.nil?

# Entitlements: sin keychain-access-groups, flutter_secure_storage falla en
# runtime con errSecMissingEntitlement (-34018) y la app muere al leer la sesion.
# Se aplica a TODAS las configurations (base y de flavor), porque un build sin
# entitlements no da error de compilacion: revienta recien al abrir la app.
ENTITLEMENTS_PATH = 'Runner/Runner.entitlements'

runner.build_configuration_list.build_configurations.each do |config|
  config.build_settings['CODE_SIGN_ENTITLEMENTS'] = ENTITLEMENTS_PATH
end

# Ademas del build setting, el archivo se agrega al arbol del proyecto para que
# sea visible y editable desde Xcode. Idempotente: no duplica la referencia.
runner_group = project.main_group['Runner']
unless runner_group.files.any? { |f| f.path == 'Runner.entitlements' }
  runner_group.new_reference('Runner.entitlements')
end

# Las configurations base tambien necesitan DISPLAY_NAME: el Info.plist lo referencia
# como $(DISPLAY_NAME) y un build sin flavor quedaria con el nombre vacio.
runner.build_configuration_list.build_configurations.each do |config|
  next if config.name =~ FLAVOR_CONFIG_PATTERN

  config.build_settings['DISPLAY_NAME'] = 'SeniatApp'
end

[project, runner, tests].compact.each { |owner| purge_flavor_configs(owner) }

FLAVORS.each do |flavor, identity|
  bundle_id = "#{BASE_BUNDLE_ID}#{identity[:suffix]}"

  MODES.each do |mode|
    name = "#{mode}-#{flavor}"

    clone_config(project, mode, name)

    runner_config = clone_config(runner, mode, name)
    runner_config.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] = bundle_id
    runner_config.build_settings['DISPLAY_NAME'] = identity[:display_name]
    # Lo lee la fase "Copy Firebase config" para elegir el plist del flavor.
    runner_config.build_settings['APP_FLAVOR'] = flavor

    next if tests.nil?

    tests_config = clone_config(tests, mode, name)
    tests_config.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] = "#{bundle_id}.RunnerTests"
    # TEST_HOST apunta al .app del Runner; se hereda del mode base y no cambia por flavor.
  end
end

# --- Firebase -------------------------------------------------------------------
# Cada flavor apunta a su propio proyecto Firebase, y en iOS esa configuracion es un
# archivo, GoogleService-Info.plist, que tiene que estar en la raiz del .app con ese
# nombre exacto. No puede haber tres en el target, asi que viven en
# ios/config/<flavor>/ y esta fase copia el que corresponde.
#
# La fase se borra y se recrea en cada corrida, igual que las configurations, para
# que el script sea idempotente y lo que queda en el proyecto sea siempre esto.
FIREBASE_PHASE_NAME = 'Copy Firebase config'

FIREBASE_SCRIPT = <<~'SH'
  set -euo pipefail

  # Las configurations base (Debug, Release, Profile) no tienen flavor: un build
  # sin --flavor no sabe a que proyecto Firebase hablar, y adivinar seria peor
  # que fallar, porque podria mandar un build de prueba al proyecto de prod.
  if [ -z "${APP_FLAVOR:-}" ]; then
    echo "error: la configuration '${CONFIGURATION}' no tiene flavor. Compila con --flavor dev|staging|prod." >&2
    exit 1
  fi

  SRC="${SRCROOT}/config/${APP_FLAVOR}/GoogleService-Info.plist"
  DST="${BUILT_PRODUCTS_DIR}/${UNLOCALIZED_RESOURCES_FOLDER_PATH}/GoogleService-Info.plist"

  if [ ! -f "$SRC" ]; then
    echo "error: falta ${SRC}. Descargalo de la consola de Firebase del proyecto de ${APP_FLAVOR}." >&2
    exit 1
  fi

  # Un plist de otro flavor compila y arranca, pero el token queda registrado en
  # otro proyecto y las notificaciones no llegan nunca, sin ningun error.
  PLIST_BUNDLE_ID="$(/usr/libexec/PlistBuddy -c 'Print :BUNDLE_ID' "$SRC")"
  if [ "$PLIST_BUNDLE_ID" != "$PRODUCT_BUNDLE_IDENTIFIER" ]; then
    echo "error: ${SRC} es de ${PLIST_BUNDLE_ID}, pero el build es ${PRODUCT_BUNDLE_IDENTIFIER}." >&2
    exit 1
  fi

  cp "$SRC" "$DST"
SH

runner.build_phases
      .select { |phase| phase.respond_to?(:name) && phase.name == FIREBASE_PHASE_NAME }
      .each(&:remove_from_project)

firebase_phase = runner.new_shell_script_build_phase(FIREBASE_PHASE_NAME)
firebase_phase.shell_script = FIREBASE_SCRIPT
firebase_phase.output_paths = [
  '$(BUILT_PRODUCTS_DIR)/$(UNLOCALIZED_RESOURCES_FOLDER_PATH)/GoogleService-Info.plist'
]
# Justo despues de copiar los recursos: tiene que estar dentro del .app antes de
# que se firme, y la firma es lo ultimo del build.
runner.build_phases.delete(firebase_phase)
resources_index = runner.build_phases.index(runner.resources_build_phase)
runner.build_phases.insert(resources_index + 1, firebase_phase)

project.save
puts "Configurations escritas en #{PROJECT_PATH}"

# --- Schemes ---------------------------------------------------------------------
# Se clona Runner.xcscheme en vez de generarlo desde cero para conservar la pre-action
# "Run Prepare Flutter Framework Script" y las referencias a los buildables.
runner_scheme_path = File.join(SCHEMES_DIR, 'Runner.xcscheme')
raise "No se encontro #{runner_scheme_path}" unless File.exist?(runner_scheme_path)

template = File.read(runner_scheme_path)

FLAVORS.each_key do |flavor|
  scheme = template.gsub(/buildConfiguration = "(#{MODES.join('|')})"/) do
    %(buildConfiguration = "#{Regexp.last_match(1)}-#{flavor}")
  end

  File.write(File.join(SCHEMES_DIR, "#{flavor}.xcscheme"), scheme)
  puts "Scheme compartido: #{flavor}.xcscheme"
end
