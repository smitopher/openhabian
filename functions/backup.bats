#!/usr/bin/env bats

load helpers.bash
load backup.bash

# Stand-ins for the installed openHAB
openhab_is_installed() { return 0; }
systemctl() { return 0; }
openhab-cli() {
  if [[ "$1" == "backup" ]]; then echo "Success! Backup made in ${BATS_TEST_TMPDIR}/backup.zip"; fi
}

setup() {
  INTERACTIVE=""
  OPENHAB_USERDATA="${BATS_TEST_TMPDIR}/userdata"
  mkdir -p "${OPENHAB_USERDATA}/secrets/openhab"
}

@test "unit-backup_names_recovery_key" {
  touch "${OPENHAB_USERDATA}/secrets/openhab/keystore.p12" "${OPENHAB_USERDATA}/secrets/openhab/master-password"

  run backup_openhab_config
  [ "$status" -eq 0 ]
  [[ $output == *"It is stored in ${BATS_TEST_TMPDIR}/backup.zip."* ]]
  [[ $output == *"you need your recovery key"* ]]
}

@test "unit-backup_without_encrypted_passwords" {
  run backup_openhab_config
  [ "$status" -eq 0 ]
  [[ $output != *"recovery key"* ]]
}

@test "unit-restore_on_new_system_names_recovery_key" {
  touch "${OPENHAB_USERDATA}/secrets/openhab/keystore.p12"

  run restore_openhab_config "${BATS_TEST_TMPDIR}/backup.zip"
  [ "$status" -eq 0 ]
  [[ $output == *"restore your recovery key"* ]]
}

@test "unit-restore_on_same_system" {
  touch "${OPENHAB_USERDATA}/secrets/openhab/keystore.p12" "${OPENHAB_USERDATA}/secrets/openhab/master-password"

  run restore_openhab_config "${BATS_TEST_TMPDIR}/backup.zip"
  [ "$status" -eq 0 ]
  [[ $output == *"was successful"* ]]
  [[ $output != *"recovery key"* ]]
}

@test "unit-amanda_excludes_master_password" {
  mkdir -p "${OPENHAB_USERDATA}/cache"
  touch "${OPENHAB_USERDATA}/cache/file" "${OPENHAB_USERDATA}/secrets/openhab/keystore.p12" "${OPENHAB_USERDATA}/secrets/openhab/master-password"

  tar --create --file "${BATS_TEST_TMPDIR}/dump.tar" --directory "$OPENHAB_USERDATA" --exclude-from="${BATS_TEST_DIRNAME}/../includes/amanda/amanda-exclude-list" .
  run tar --list --file "${BATS_TEST_TMPDIR}/dump.tar"
  [[ $output == *"./secrets/openhab/keystore.p12"* ]]
  [[ $output != *"master-password"* ]]
}
