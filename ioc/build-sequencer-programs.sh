#!/bin/bash
# Discover sequencer programs in config and add them to seq_list and dbd
SEQ_LIST=/epics/ioc/seq_list
IOC_DBD=/epics/generic-source/ioc/iocApp/src/sequencer_programs.dbd

while IFS= read -r -d '' st_file; do
    cp "${st_file}" /epics/generic-source/ioc/iocApp/src/
    printf '%s\n' "$(basename "${st_file}")" >> "${SEQ_LIST}"

    while IFS= read -r program_name; do
        registrar="registrar(${program_name}Registrar)"
        if ! grep -Fqx "${registrar}" "${IOC_DBD}"; then
            printf '%s\n' "${registrar}"
            printf '%s\n' "${registrar}" >> "${IOC_DBD}"
        fi

    done < <(grep -Eo 'program[[:space:]]+[[:alnum:]_]+[[:space:]]*' "${st_file}" | sed -E 's/^program[[:space:]]+([[:alnum:]_]+).*/\1/')
done < <(find /epics/ioc/config -type f -name '*.st' -print0)

# Rebuild IOC, including the sequencer programs
make -C "/epics/generic-source/ioc"

# Copy generated IOC, which includes the sequencer programs, to the Pod's shared data
mkdir -p /data/sequencer_programs
cp "/epics/generic-source/ioc/bin/${EPICS_HOST_ARCH}/ioc" "/data/sequencer_programs/"
