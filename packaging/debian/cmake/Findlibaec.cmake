# The private, checksum-pinned libaec built by scripts/build-static-aec.sh.
# Do not select Ubuntu's older libaec or expose our copy as a system package.
set(_aec_root "${CMAKE_CURRENT_LIST_DIR}/../aec")
find_path(libaec_INCLUDE_DIR libaec.h PATHS "${_aec_root}/include" NO_DEFAULT_PATH)
find_library(libaec_LIBRARY NAMES libaec.a PATHS "${_aec_root}/lib" NO_DEFAULT_PATH)
if(libaec_INCLUDE_DIR)
    file(STRINGS "${libaec_INCLUDE_DIR}/libaec.h" _aec_version_line
        REGEX "^#define AEC_VERSION_STR ")
    string(REGEX MATCH "[0-9]+\\.[0-9]+\\.[0-9]+" libaec_VERSION "${_aec_version_line}")
endif()
include(FindPackageHandleStandardArgs)
find_package_handle_standard_args(libaec
    REQUIRED_VARS libaec_LIBRARY libaec_INCLUDE_DIR VERSION_VAR libaec_VERSION)
if(libaec_FOUND AND NOT TARGET libaec::aec)
    add_library(libaec::aec STATIC IMPORTED)
    set_target_properties(libaec::aec PROPERTIES
        IMPORTED_LOCATION "${libaec_LIBRARY}"
        INTERFACE_INCLUDE_DIRECTORIES "${libaec_INCLUDE_DIR}")
endif()
