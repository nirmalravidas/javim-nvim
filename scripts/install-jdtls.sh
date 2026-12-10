#!/usr/bin/env bash
set -euo pipefail

version="1.63.0"
data_root="${XDG_DATA_HOME:-$HOME/.local/share}/javim-nvim"
download_dir="${data_root}/jdtls-downloads"
package_dir="${data_root}/jdtls/${version}"
install_root="${data_root}/jdtls"
release_url="https://download.eclipse.org/jdtls/milestones/${version}"

if [[ ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  printf 'Invalid JDTLS version: %s\n' "$version" >&2
  exit 1
fi

if [[ ! -x "${package_dir}/bin/jdtls" ]]; then
  if [[ -e "$package_dir" ]]; then
    printf 'JDTLS destination exists but is incomplete: %s\n' "$package_dir" >&2
    exit 1
  fi

  mkdir -p "$download_dir" "$install_root"
  archive_name="$(curl --fail --location --silent --show-error "${release_url}/latest.txt")"
  archive_name="${archive_name//$'\r'/}"
  if [[ ! "$archive_name" == "jdt-language-server-${version}-"????????????".tar.gz" ]]; then
    printf 'Unexpected JDTLS archive name for version %s: %s\n' "$version" "$archive_name" >&2
    exit 1
  fi

  archive_url="${release_url}/${archive_name}"
  checksum_url="${archive_url}.sha256"
  expected_sha256="$(curl --fail --location --silent --show-error "$checksum_url")"
  expected_sha256="${expected_sha256%%[[:space:]]*}"
  if [[ ! "$expected_sha256" =~ ^[[:xdigit:]]{64}$ ]]; then
    printf 'Invalid SHA-256 checksum metadata from %s\n' "$checksum_url" >&2
    exit 1
  fi

  archive_path="$(mktemp "${download_dir}/jdtls-${version}.XXXXXX")"
  staging_dir="$(mktemp -d "${install_root}/.${version}.XXXXXX")"
  trap 'rm -f "$archive_path"; rm -rf "$staging_dir"' EXIT

  curl --fail --location --silent --show-error "$archive_url" --output "$archive_path"
  actual_sha256="$(sha256sum "$archive_path" | cut -d ' ' -f 1)"
  if [[ "$actual_sha256" != "$expected_sha256" ]]; then
    printf 'JDTLS archive checksum mismatch: expected %s, got %s\n' "$expected_sha256" "$actual_sha256" >&2
    exit 1
  fi

  tar -xzf "$archive_path" --directory "$staging_dir"
  if [[ ! -x "${staging_dir}/bin/jdtls" ]]; then
    printf 'The JDTLS archive did not contain an executable bin/jdtls launcher.\n' >&2
    exit 1
  fi

  mv "$staging_dir" "$package_dir"
  printf 'Installed JDTLS %s at %s\n' "$version" "$package_dir"
else
  printf 'JDTLS %s is already installed at %s\n' "$version" "$package_dir"
fi

version_tmp="$(mktemp "${data_root}/.jdtls-version.XXXXXX")"
printf '%s\n' "$version" > "$version_tmp"
mv "$version_tmp" "${data_root}/jdtls-version"
