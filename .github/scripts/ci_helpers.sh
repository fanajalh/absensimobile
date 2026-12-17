#!/usr/bin/env bash
# Shared error reporting & validation helpers for Griyasoft PKL GitHub Actions.

ci_strip_ansi() {
  sed -r 's/\x1B\[[0-9;]*[mK]//g'
}

ci_fail() {
  local code="$1"
  local location="$2"
  local title="$3"
  local fix="$4"
  local log_file="${5:-}"

  echo "1" > /tmp/ci_reported_error

  echo ""
  echo "=================================================================="
  echo "  GAGAL [$code] $title"
  echo "  Lokasi : $location"
  echo "  Solusi : $fix"
  echo "=================================================================="

  local single_line_fix
  single_line_fix="$(printf '%s' "$fix" | tr '\n' ' ' | sed 's/  */ /g')"
  echo "::error title=[$code] $title::Lokasi: $location | $single_line_fix"

  if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
    {
      echo "## ❌ Build Gagal — \`$code\`"
      echo ""
      echo "| Field | Keterangan |"
      echo "|---|---|"
      echo "| **Kode Error** | \`$code\` |"
      echo "| **Judul** | $title |"
      echo "| **Lokasi / Step** | \`$location\` |"
      echo "| **Solusi** | $single_line_fix |"
      echo ""
      if [[ -n "$log_file" && -f "$log_file" ]]; then
        local highlights
        highlights="$(ci_strip_ansi < "$log_file" | grep -iE '(error:|failure:|exception|what went wrong|\[err-|could not resolve|execution failed|duplicate class|missingplugin|missing classes|androidlint|nosuchmethoderror|unsupportedclassversionerror|^-dontwarn|unauthorized|401|403|404)' | tail -n 30 || true)"
        if [[ -n "$highlights" ]]; then
          echo "### Ringkasan Baris Error"
          echo '```text'
          echo "$highlights"
          echo '```'
        fi
        echo "<details><summary>Lihat 40 baris terakhir log</summary>"
        echo ""
        echo '```text'
        ci_strip_ansi < "$log_file" | tail -n 40
        echo '```'
        echo "</details>"
        echo ""
      fi
    } >> "$GITHUB_STEP_SUMMARY"
  fi

  exit 1
}

ci_warn() {
  local code="$1"
  local title="$2"
  local message="$3"
  echo "::warning title=[$code] $title::$message"
}

ci_parse_version() {
  if [[ ! -f "pubspec.yaml" ]]; then
    ci_fail "ERR-ENV-01" "pubspec.yaml" "File pubspec.yaml tidak ditemukan" \
      "Pastikan folder root repository GitHub adalah folder proyek Flutter (bukan folder parent di luarnya)."
  fi

  local raw_line
  raw_line="$(tr -d '\r' < pubspec.yaml | grep -E '^[[:space:]]*version:[[:space:]]*' | head -n 1 || true)"
  if [[ -z "$raw_line" ]]; then
    ci_fail "ERR-ENV-02" "pubspec.yaml (baris version:)" "Field version: tidak ditemukan" \
      "Tambahkan baris seperti 'version: 1.0.0+1' di pubspec.yaml."
  fi

  local raw_ver
  raw_ver="$(printf '%s' "$raw_line" | sed -E 's/^[[:space:]]*version:[[:space:]]*//; s/[[:space:]]*#.*$//; s/["'\'']//g; s/[[:space:]]+$//')"

  if [[ "$raw_ver" =~ ^([0-9]+\.[0-9]+\.[0-9]+)\+([0-9]+)$ ]]; then
    VERSION_NAME="${BASH_REMATCH[1]}"
    BUILD_NUMBER="${BASH_REMATCH[2]}"
  elif [[ "$raw_ver" =~ ^([0-9]+\.[0-9]+\.[0-9]+)$ ]]; then
    VERSION_NAME="${BASH_REMATCH[1]}"
    BUILD_NUMBER="1"
    ci_warn "WARN-VER-01" "Build number kosong" "version: $raw_ver tidak memakai '+N', otomatis memakai build number 1."
  else
    ci_fail "ERR-ENV-02" "pubspec.yaml (version: $raw_ver)" "Format version: tidak valid" \
      "Gunakan format 'X.Y.Z+N' (contoh: 'version: 1.0.0+1')."
  fi

  FULL_VERSION="${VERSION_NAME}+${BUILD_NUMBER}"
  export VERSION_NAME BUILD_NUMBER FULL_VERSION
}

ci_check_shorebird_state() {
  SHOREBIRD_READY="false"
  SHOREBIRD_REASON=""

  if [[ -z "${SHOREBIRD_TOKEN:-}" ]]; then
    SHOREBIRD_REASON="Secret SHOREBIRD_TOKEN belum diisi di Settings > Secrets and variables > Actions."
    return 0
  fi

  if [[ ! -f "shorebird.yaml" ]]; then
    SHOREBIRD_REASON="File shorebird.yaml belum ada di root repo. Jalankan 'shorebird init' lalu commit shorebird.yaml."
    return 0
  fi

  local app_id
  app_id="$(tr -d '\r' < shorebird.yaml | grep -E '^[[:space:]]*app_id:[[:space:]]*' | head -n 1 | sed -E 's/^[[:space:]]*app_id:[[:space:]]*//; s/[[:space:]]*#.*$//; s/["'\'']//g; s/[[:space:]]+$//' || true)"
  if [[ -z "$app_id" || "$app_id" == *"YOUR_SHOREBIRD_APP_ID"* ]]; then
    SHOREBIRD_REASON="app_id di shorebird.yaml masih kosong atau placeholder."
    return 0
  fi

  if ! tr -d '\r' < pubspec.yaml | grep -qE '^[[:space:]]*-[[:space:]]*shorebird\.yaml([[:space:]]|$)'; then
    SHOREBIRD_REASON="shorebird.yaml belum terdaftar di bagian flutter > assets pada pubspec.yaml."
    return 0
  fi

  SHOREBIRD_READY="true"
  SHOREBIRD_APP_ID="$app_id"
  export SHOREBIRD_READY SHOREBIRD_APP_ID SHOREBIRD_REASON
}
