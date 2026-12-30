#!/bin/bash
set -euo pipefail

output_dir=${SEQUENCER_OUTPUT_DIR:?SEQUENCER_OUTPUT_DIR must name the build output directory}
source_dir="${SOURCE_FOLDER:-/epics/generic-source}/ioc"
src_dir="${source_dir}/iocApp/src"
config_dir="${IOC}/config"
SEQ_LIST="${src_dir}/seq_list"
IOC_DBD="${src_dir}/sequencer_programs.dbd"

mkdir -p "${output_dir}"
rm -f "${output_dir}/ioc"
[[ -d "${config_dir}" ]] || { echo "Config directory not found: ${config_dir}" >&2; exit 1; }

# Discover sequencer programs in config and add them to seq_list and dbd
: > "${SEQ_LIST}"
: > "${IOC_DBD}"

find -L "${config_dir}" -maxdepth 1 -type f -name '*.st' -print0 | while IFS= read -r -d '' st_file; do
    filename=$(basename "${st_file}")
    cp "${st_file}" "${src_dir}/"
    printf '%s\n' "${filename}" >> "${SEQ_LIST}"

    awk '{
        while (match($0, /program[[:space:]]+[[:alnum:]_]+[[:space:]]*/)) {
            declaration = substr($0, RSTART, RLENGTH)
            sub(/^program[[:space:]]+/, "", declaration)
            sub(/[[:space:]]+$/, "", declaration)
            print declaration
            $0 = substr($0, RSTART + RLENGTH)
        }
    }' "${st_file}" | while IFS= read -r program_name; do
        registrar="registrar(${program_name}Registrar)"
        if ! grep -Fqx "${registrar}" "${IOC_DBD}"; then
            printf '%s\n' "${registrar}"
            printf '%s\n' "${registrar}" >> "${IOC_DBD}"
        fi
    done
done

# Rebuild IOC, including the sequencer programs
make -C "${source_dir}"

# Copy the executable to the shared output directory.
cp "${source_dir}/bin/${EPICS_HOST_ARCH}/ioc" "${output_dir}/ioc"
