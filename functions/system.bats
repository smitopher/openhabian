#!/usr/bin/env bats

load helpers.bash
load system.bash

mode() {
  stat -c '%a' "$1"
}

@test "unit-openhab_folder_access" {
  local userdata="${BATS_TEST_TMPDIR}/userdata"
  local conf="${BATS_TEST_TMPDIR}/conf"
  local outside="${BATS_TEST_TMPDIR}/outside"

  mkdir -p "${userdata}/secrets/openhab" "${userdata}/openbao/data" "${userdata}/etc/secrets" "$conf"
  touch "${userdata}/secrets/openhab/master-password" "${userdata}/openbao/data/vault.db" "${userdata}/etc/secrets/file" "${conf}/test.items" "$outside"
  ln -s "$outside" "${conf}/link"
  chmod -R u=rwX,go=rX "$userdata" "$conf"
  chmod 644 "$outside"
  chmod -R u=rwX,go= "${userdata}/secrets" "${userdata}/openbao"

  run set_openhab_folder_access "$userdata" "$conf" "$userdata"
  [ "$status" -eq 0 ]

  # the group gets write access
  [ "$(mode "$userdata")" = "775" ]
  [ "$(mode "$conf")" = "775" ]
  [ "$(mode "${conf}/test.items")" = "664" ]
  # only the folders directly in userdata are private
  [ "$(mode "${userdata}/etc/secrets")" = "775" ]
  [ "$(mode "${userdata}/etc/secrets/file")" = "664" ]
  # the target of a link does not change
  [ "$(mode "$outside")" = "644" ]
  # the private folders stay private
  [ "$(mode "${userdata}/secrets")" = "700" ]
  [ "$(mode "${userdata}/secrets/openhab/master-password")" = "600" ]
  [ "$(mode "${userdata}/openbao/data")" = "700" ]
  [ "$(mode "${userdata}/openbao/data/vault.db")" = "600" ]
}

@test "unit-openhab_folder_access_repair" {
  local userdata="${BATS_TEST_TMPDIR}/userdata"

  mkdir -p "${userdata}/secrets/openhab"
  touch "${userdata}/secrets/openhab/master-password"
  # an older openHABian gave the group access
  chmod -R 770 "$userdata"

  run set_openhab_folder_access "$userdata" "$userdata"
  [ "$status" -eq 0 ]
  [ "$(mode "${userdata}/secrets")" = "700" ]
  [ "$(mode "${userdata}/secrets/openhab/master-password")" = "700" ]
}

@test "unit-openhab_folder_access_missing_folder" {
  run set_openhab_folder_access "${BATS_TEST_TMPDIR}/none" "${BATS_TEST_TMPDIR}/none"
  [ "$status" -ne 0 ]
}
