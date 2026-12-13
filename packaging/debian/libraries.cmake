# ecbuild can build both library types without patching upstream sources.
# Match Ubuntu's static archive names and keep the generated CMake exports valid.
foreach(library eccodes eccodes_f90)
    if(NOT TARGET ${library}-static)
        message(FATAL_ERROR "Missing static target: ${library}-static")
    endif()
    set_target_properties(${library}-static PROPERTIES OUTPUT_NAME ${library}_static)
endforeach()

# The development archive absorbs AEC after compilation. Remove its external
# link requirement from the exported target, keeping other dependencies intact.
get_target_property(_eccodes_static_links eccodes-static INTERFACE_LINK_LIBRARIES)
list(FILTER _eccodes_static_links EXCLUDE REGEX "libaec::aec|/debian/aec/.*libaec\\.a")
set_target_properties(eccodes-static PROPERTIES
    INTERFACE_LINK_LIBRARIES "${_eccodes_static_links}")
# Keep bundled AEC symbols private to the shared library, even when an
# application also loads Ubuntu's libaec through another dependency.
target_link_options(eccodes PRIVATE "LINKER:--exclude-libs,libaec.a")

# A static Fortran consumer must also use the static C/C++ implementation.
get_target_property(_fortran_static_links eccodes_f90-static INTERFACE_LINK_LIBRARIES)
string(REPLACE "$<LINK_ONLY:eccodes>" "$<LINK_ONLY:eccodes-static>"
    _fortran_static_links "${_fortran_static_links}")
set_target_properties(eccodes_f90-static PROPERTIES
    INTERFACE_LINK_LIBRARIES "${_fortran_static_links}")
