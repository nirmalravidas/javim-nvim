#!/usr/bin/env bash
set -euo pipefail

version="1.63.0"
build="202610191322"
archive_name="jdt-language-server-${version}-${build}.tar.gz"
archive_url="https://download.eclipse.org/jdtls/snapshots/${archive_name}"
expected_sha256="b1f2abe0b3cccb462cf64fb4a5587c7d09df60cf8be7748b152cbd89d018bdc4"
data_root="${XDG_DATA_HOME:-$HOME/.local/share}/java-development-nvim"
download_dir="${data_root}/jdtls-downloads"
package_dir="${data_root}/jdtls/${version}"
install_root="${data_root}/jdtls"

if [[ -x "${package_dir}/bin/jdtls" ]]; then
  printf 'JDTLS %s is already installed at %s\n' "$version" "$package_dir"
  exit 0
fi

if [[ -e "$package_dir" ]]; then
  printf 'JDTLS destination exists but is incomplete: %s\n' "$package_dir" >&2
  exit 1
fi

mkdir -p "$download_dir" "$install_root"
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
