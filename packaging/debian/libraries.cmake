# ecbuild can build both library types without patching upstream sources.
# Match Ubuntu's static archive names and keep the generated CMake exports valid.
foreach(library eccodes eccodes_f90)
    if(NOT TARGET ${library}-static)
        message(FATAL_ERROR "Missing static target: ${library}-static")
    endif()
    set_target_properties(${library}-static PROPERTIES OUTPUT_NAME ${library}_static)
endforeach()
