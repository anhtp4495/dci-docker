# Added to the RT7 build via -DBUILD_EXTERNAL_PROJECT_PATH=<this folder>, so every
# variable of the RT7 root scope (Rt7InstallDir, CMAKE_*, ...) is visible here.

# Destinations of the copy. Override with -DRt7BinCopyDirs=<path>;<path>;...
set(Rt7BinCopyDirs
    "D:/Workspace/Products/OpenTestSystem/src/Dotnet/Debug/Otf"
    "D:/Workspace/Products/OpenTestSystem/src/Rt2ndGen/Dotnet/Debug"
    CACHE STRING "Directories that \${Rt7InstallDir}bin is copied into.")

# copy_directory_if_different skips unchanged files; it needs CMake 3.26.
if(CMAKE_VERSION VERSION_GREATER_EQUAL 3.26)
    set(Rt7CopyDirectoryCommand copy_directory_if_different)
else()
    set(Rt7CopyDirectoryCommand copy_directory)
endif()

set(Rt7CopyCommands "")
foreach(copy_dir IN LISTS Rt7BinCopyDirs)
    list(APPEND Rt7CopyCommands
        COMMAND ${CMAKE_COMMAND} -E make_directory "${copy_dir}"
        COMMAND ${CMAKE_COMMAND} -E ${Rt7CopyDirectoryCommand}
            "${Rt7InstallDir}bin"
            "${copy_dir}"
    )
    message(STATUS "custom-otx-rt: ${Rt7InstallDir}bin -> ${copy_dir}")
endforeach()

add_custom_target(copy-rt7-bin ALL
    ${Rt7CopyCommands}
    COMMENT "Copying ${Rt7InstallDir}bin into ${Rt7BinCopyDirs}"
    VERBATIM
)

# Collect every target declared under otxruntime, recursively.
function(rt7_collect_targets dir out_var)
    get_property(targets_in_dir DIRECTORY "${dir}" PROPERTY BUILDSYSTEM_TARGETS)
    get_property(sub_dirs DIRECTORY "${dir}" PROPERTY SUBDIRECTORIES)
    foreach(sub_dir IN LISTS sub_dirs)
        rt7_collect_targets("${sub_dir}" targets_in_sub_dir)
        list(APPEND targets_in_dir ${targets_in_sub_dir})
    endforeach()
    set(${out_var} "${targets_in_dir}" PARENT_SCOPE)
endfunction()

# Those targets fill ${Rt7InstallDir}bin in their POST_BUILD steps,
# so the copy must run after all of them.
rt7_collect_targets("${CMAKE_SOURCE_DIR}/otxruntime" Rt7RuntimeTargets)
if(Rt7RuntimeTargets)
    add_dependencies(copy-rt7-bin ${Rt7RuntimeTargets})
endif()
