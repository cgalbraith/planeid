#!/usr/bin/env python3
"""Generate PlaneID.xcodeproj/project.pbxproj"""

import os
import hashlib

ROOT = os.path.dirname(os.path.abspath(__file__))
PROJECT_DIR = os.path.join(ROOT, "PlaneID.xcodeproj")
PBXPROJ = os.path.join(PROJECT_DIR, "project.pbxproj")

# Fixed target UUIDs (must match xcscheme BlueprintIdentifiers)
APP_TARGET_UUID = "A1B2C3D401234567890ABCD"
TEST_TARGET_UUID = "B2C3D4E501234567890ABCE"
PROJECT_UUID = "C3D4E5F601234567890ABCF"

def uid(seed: str) -> str:
    h = hashlib.md5(f"planeid-{seed}".encode()).hexdigest()[:24].upper()
    return h

APP_SOURCES = [
    "PlaneID/App/PlaneIDApp.swift",
    "PlaneID/App/AppModel.swift",
    "PlaneID/App/ContentView.swift",
    "PlaneID/App/SettingsView.swift",
    "PlaneID/Models/Aircraft.swift",
    "PlaneID/Models/OpenSkyModels.swift",
    "PlaneID/Utilities/Geodesy.swift",
    "PlaneID/Services/FlightDataProviding.swift",
    "PlaneID/Services/OpenSkyClient.swift",
    "PlaneID/Services/MockFlightDataProvider.swift",
    "PlaneID/Services/AircraftMatcher.swift",
    "PlaneID/Services/AircraftRegistry.swift",
    "PlaneID/Services/RouteEnricher.swift",
    "PlaneID/Services/LocationManager.swift",
    "PlaneID/Features/ARSpotter/ARSpotterView.swift",
    "PlaneID/Features/ARSpotter/ReticleView.swift",
    "PlaneID/Features/ARSpotter/AircraftHUDView.swift",
    "PlaneID/Features/ARSpotter/CameraARView.swift",
]

TEST_SOURCES = [
    "PlaneIDTests/AircraftMatcherTests.swift",
    "PlaneIDTests/OpenSkyClientTests.swift",
    "PlaneIDTests/GeodesyTests.swift",
    "PlaneIDTests/EnrichmentTests.swift",
]

APP_RESOURCES = [
    "PlaneID/Resources/mock_aircraft.json",
    "PlaneID/Assets.xcassets",
]

EXTRA_FILE_REFS = [
    "PlaneID/Info.plist",
]

# Build file and ref maps
file_refs = {}
build_files = {}

def file_ref(path: str) -> str:
    if path not in file_refs:
        file_refs[path] = uid(f"ref-{path}")
    return file_refs[path]

def build_file(path: str, target: str) -> str:
    key = f"{path}-{target}"
    if key not in build_files:
        build_files[key] = uid(f"build-{key}")
    return build_files[key]

app_source_build_files = [build_file(p, "app") for p in APP_SOURCES]
test_source_build_files = [build_file(p, "test") for p in TEST_SOURCES]
app_resource_build_files = [build_file(p, "app-res") for p in APP_RESOURCES]

groups = {
    "root": uid("group-root"),
    "planeid": uid("group-planeid"),
    "app": uid("group-app"),
    "models": uid("group-models"),
    "utilities": uid("group-utilities"),
    "services": uid("group-services"),
    "features": uid("group-features"),
    "arspotter": uid("group-arspotter"),
    "resources": uid("group-resources"),
    "tests": uid("group-tests"),
    "products": uid("group-products"),
}

app_product_ref = uid("product-app")
test_product_ref = uid("product-test")

app_sources_phase = uid("phase-app-sources")
app_resources_phase = uid("phase-app-resources")
app_frameworks_phase = uid("phase-app-frameworks")
test_sources_phase = uid("phase-test-sources")
test_frameworks_phase = uid("phase-test-frameworks")
test_resources_phase = uid("phase-test-resources")

app_target_config_list = uid("config-list-app-target")
test_target_config_list = uid("config-list-test-target")
project_config_list = uid("config-list-project")

app_debug_config = uid("config-app-debug")
app_release_config = uid("config-app-release")
test_debug_config = uid("config-test-debug")
test_release_config = uid("config-test-release")
project_debug_config = uid("config-project-debug")
project_release_config = uid("config-project-release")

native_target_app = APP_TARGET_UUID
native_target_test = TEST_TARGET_UUID
project_object = PROJECT_UUID

lines = []
def w(s=""):
    lines.append(s)

w("// !$*UTF8*$!")
w("{")
w("	archiveVersion = 1;")
w("	classes = {};")
w("	objectVersion = 56;")
w("	objects = {")

# PBXBuildFile section
w("")
w("/* Begin PBXBuildFile section */")
for path in APP_SOURCES:
    bf = build_file(path, "app")
    fr = file_ref(path)
    w(f"		{bf} /* {os.path.basename(path)} in Sources */ = {{isa = PBXBuildFile; fileRef = {fr} /* {os.path.basename(path)} */; }};")
for path in APP_RESOURCES:
    bf = build_file(path, "app-res")
    fr = file_ref(path)
    name = os.path.basename(path)
    if path.endswith(".json"):
        w(f"		{bf} /* {name} in Resources */ = {{isa = PBXBuildFile; fileRef = {fr} /* {name} */; }};")
    elif path.endswith(".xcassets"):
        w(f"		{bf} /* {name} in Resources */ = {{isa = PBXBuildFile; fileRef = {fr} /* {name} */; }};")
    else:
        w(f"		{bf} /* {name} in Resources */ = {{isa = PBXBuildFile; fileRef = {fr} /* {name} */; }};")
for path in TEST_SOURCES:
    bf = build_file(path, "test")
    fr = file_ref(path)
    w(f"		{bf} /* {os.path.basename(path)} in Sources */ = {{isa = PBXBuildFile; fileRef = {fr} /* {os.path.basename(path)} */; }};")
test_xctest_bf = uid("build-xctest")
w(f"		{test_xctest_bf} /* XCTest.framework in Frameworks */ = {{isa = PBXBuildFile; fileRef = {uid('ref-xctest')} /* XCTest.framework */; }};")
w("/* End PBXBuildFile section */")

# PBXFileReference section
w("")
w("/* Begin PBXFileReference section */")
w(f"		{app_product_ref} /* PlaneID.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = PlaneID.app; sourceTree = BUILT_PRODUCTS_DIR; }};")
w(f"		{test_product_ref} /* PlaneIDTests.xctest */ = {{isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = PlaneIDTests.xctest; sourceTree = BUILT_PRODUCTS_DIR; }};")
for path in APP_SOURCES + TEST_SOURCES + APP_RESOURCES + EXTRA_FILE_REFS:
    name = os.path.basename(path)
    fr = file_ref(path)
    if path.endswith(".swift"):
        w(f"		{fr} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {name}; sourceTree = \"<group>\"; }};")
    elif path.endswith(".json"):
        w(f"		{fr} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = text.json; path = {name}; sourceTree = \"<group>\"; }};")
    elif path.endswith(".xcassets"):
        w(f"		{fr} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = {name}; sourceTree = \"<group>\"; }};")
    elif path.endswith(".plist"):
        w(f"		{fr} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = {name}; sourceTree = \"<group>\"; }};")
w(f"		{uid('ref-xctest')} /* XCTest.framework */ = {{isa = PBXFileReference; lastKnownFileType = wrapper.framework; name = XCTest.framework; path = Platform/Developer/Library/Frameworks/XCTest.framework; sourceTree = DEVELOPER_DIR; }};")
w("/* End PBXFileReference section */")

# PBXFrameworksBuildPhase
w("")
w("/* Begin PBXFrameworksBuildPhase section */")
w(f"		{app_frameworks_phase} /* Frameworks */ = {{")
w("			isa = PBXFrameworksBuildPhase;")
w("			buildActionMask = 2147483647;")
w("			files = (")
w("			);")
w("			runOnlyForDeploymentPostprocessing = 0;")
w("		};")
w(f"		{test_frameworks_phase} /* Frameworks */ = {{")
w("			isa = PBXFrameworksBuildPhase;")
w("			buildActionMask = 2147483647;")
w("			files = (")
w(f"				{test_xctest_bf} /* XCTest.framework in Frameworks */,")
w("			);")
w("			runOnlyForDeploymentPostprocessing = 0;")
w("		};")
w("/* End PBXFrameworksBuildPhase section */")

# PBXGroup section
w("")
w("/* Begin PBXGroup section */")
w(f"		{groups['root']} = {{")
w("			isa = PBXGroup;")
w("			children = (")
w(f"				{groups['planeid']} /* PlaneID */,")
w(f"				{groups['tests']} /* PlaneIDTests */,")
w(f"				{groups['products']} /* Products */,")
w("			);")
w("			sourceTree = \"<group>\";")
w("		};")
w(f"		{groups['products']} /* Products */ = {{")
w("			isa = PBXGroup;")
w("			children = (")
w(f"				{app_product_ref} /* PlaneID.app */,")
w(f"				{test_product_ref} /* PlaneIDTests.xctest */,")
w("			);")
w("			name = Products;")
w("			sourceTree = \"<group>\";")
w("		};")

# PlaneID group
w(f"		{groups['planeid']} /* PlaneID */ = {{")
w("			isa = PBXGroup;")
w("			children = (")
for c in [groups['app'], groups['models'], groups['utilities'], groups['services'], groups['features'], groups['resources']]:
    label = {
        groups['app']: "App",
        groups['models']: "Models",
        groups['utilities']: "Utilities",
        groups['services']: "Services",
        groups['features']: "Features",
        groups['resources']: "Resources",
    }[c]
    w(f"				{c} /* {label} */,")
w(f"				{file_ref('PlaneID/Assets.xcassets')} /* Assets.xcassets */,")
w(f"				{file_ref('PlaneID/Info.plist')} /* Info.plist */,")
w("			);")
w("			path = PlaneID;")
w("			sourceTree = \"<group>\";")
w("		};")

def write_file_group(gid, name, path_prefix, files, is_path_group=False):
    w(f"		{gid} /* {name} */ = {{")
    w("			isa = PBXGroup;")
    w("			children = (")
    for f in files:
        w(f"				{file_ref(f)} /* {os.path.basename(f)} */,")
    w("			);")
    if is_path_group:
        w(f"			path = {name};")
    w("			sourceTree = \"<group>\";")
    w("		};")

write_file_group(groups['app'], "App", "PlaneID/App", [p for p in APP_SOURCES if "/App/" in p], True)
write_file_group(groups['models'], "Models", "PlaneID/Models", [p for p in APP_SOURCES if "/Models/" in p], True)
write_file_group(groups['utilities'], "Utilities", "PlaneID/Utilities", [p for p in APP_SOURCES if "/Utilities/" in p], True)
write_file_group(groups['services'], "Services", "PlaneID/Services", [p for p in APP_SOURCES if "/Services/" in p], True)

w(f"		{groups['features']} /* Features */ = {{")
w("			isa = PBXGroup;")
w("			children = (")
w(f"				{groups['arspotter']} /* ARSpotter */,")
w("			);")
w("			path = Features;")
w("			sourceTree = \"<group>\";")
w("		};")
write_file_group(groups['arspotter'], "ARSpotter", "PlaneID/Features/ARSpotter", [p for p in APP_SOURCES if "/ARSpotter/" in p], True)
write_file_group(groups['resources'], "Resources", "PlaneID/Resources", ["PlaneID/Resources/mock_aircraft.json"], True)

w(f"		{groups['tests']} /* PlaneIDTests */ = {{")
w("			isa = PBXGroup;")
w("			children = (")
for p in TEST_SOURCES:
    w(f"				{file_ref(p)} /* {os.path.basename(p)} */,")
w("			);")
w("			path = PlaneIDTests;")
w("			sourceTree = \"<group>\";")
w("		};")
w("/* End PBXGroup section */")

# PBXNativeTarget
w("")
w("/* Begin PBXNativeTarget section */")
w(f"		{native_target_app} /* PlaneID */ = {{")
w("			isa = PBXNativeTarget;")
w("			buildConfigurationList = {app_target_config_list} /* Build configuration list for PBXNativeTarget \"PlaneID\" */;".format(app_target_config_list=app_target_config_list))
w("			buildPhases = (")
w(f"				{app_sources_phase} /* Sources */,")
w(f"				{app_frameworks_phase} /* Frameworks */,")
w(f"				{app_resources_phase} /* Resources */,")
w("			);")
w("			buildRules = ();")
w("			dependencies = ();")
w("			name = PlaneID;")
w(f"			productName = PlaneID;")
w(f"			productReference = {app_product_ref} /* PlaneID.app */;")
w("			productType = \"com.apple.product-type.application\";")
w("		};")
w(f"		{native_target_test} /* PlaneIDTests */ = {{")
w("			isa = PBXNativeTarget;")
w("			buildConfigurationList = {test_target_config_list} /* Build configuration list for PBXNativeTarget \"PlaneIDTests\" */;".format(test_target_config_list=test_target_config_list))
w("			buildPhases = (")
w(f"				{test_sources_phase} /* Sources */,")
w(f"				{test_frameworks_phase} /* Frameworks */,")
w(f"				{test_resources_phase} /* Resources */,")
w("			);")
w("			buildRules = ();")
w("			dependencies = (")
dep_uuid = uid("target-dep")
w(f"				{dep_uuid} /* PBXTargetDependency */,")
w("			);")
w("			name = PlaneIDTests;")
w(f"			productName = PlaneIDTests;")
w(f"			productReference = {test_product_ref} /* PlaneIDTests.xctest */;")
w("			productType = \"com.apple.product-type.bundle.unit-test\";")
w("		};")
w("/* End PBXNativeTarget section */")

# PBXProject
w("")
w("/* Begin PBXProject section */")
w(f"		{project_object} /* Project object */ = {{")
w("			isa = PBXProject;")
w("			attributes = {")
w("				BuildIndependentTargetsInParallel = 1;")
w("				LastSwiftUpdateCheck = 1500;")
w("				LastUpgradeCheck = 1500;")
w("				TargetAttributes = {")
w(f"					{native_target_app} = {{")
w("						CreatedOnToolsVersion = 15.0;")
w("					};")
w(f"					{native_target_test} = {{")
w("						CreatedOnToolsVersion = 15.0;")
w(f"						TestTargetID = {native_target_app};")
w("					};")
w("				};")
w("			};")
w(f"			buildConfigurationList = {project_config_list} /* Build configuration list for PBXProject \"PlaneID\" */;")
w("			compatibilityVersion = \"Xcode 14.0\";")
w("			developmentRegion = en;")
w("			hasScannedForEncodings = 0;")
w("			knownRegions = (")
w("				en,")
w("				Base,")
w("			);")
w(f"			mainGroup = {groups['root']};")
w("			productRefGroup = {products} /* Products */;".format(products=groups['products']))
w("			projectDirPath = \"\";")
w("			projectRoot = \"\";")
w("			targets = (")
w(f"				{native_target_app} /* PlaneID */,")
w(f"				{native_target_test} /* PlaneIDTests */,")
w("			);")
w("		};")
w("/* End PBXProject section */")

# PBXResourcesBuildPhase
w("")
w("/* Begin PBXResourcesBuildPhase section */")
w(f"		{app_resources_phase} /* Resources */ = {{")
w("			isa = PBXResourcesBuildPhase;")
w("			buildActionMask = 2147483647;")
w("			files = (")
for path in APP_RESOURCES:
    bf = build_file(path, "app-res")
    w(f"				{bf} /* {os.path.basename(path)} in Resources */,")
w("			);")
w("			runOnlyForDeploymentPostprocessing = 0;")
w("		};")
w(f"		{test_resources_phase} /* Resources */ = {{")
w("			isa = PBXResourcesBuildPhase;")
w("			buildActionMask = 2147483647;")
w("			files = (")
w("			);")
w("			runOnlyForDeploymentPostprocessing = 0;")
w("		};")
w("/* End PBXResourcesBuildPhase section */")

# PBXSourcesBuildPhase
w("")
w("/* Begin PBXSourcesBuildPhase section */")
w(f"		{app_sources_phase} /* Sources */ = {{")
w("			isa = PBXSourcesBuildPhase;")
w("			buildActionMask = 2147483647;")
w("			files = (")
for path in APP_SOURCES:
    bf = build_file(path, "app")
    w(f"				{bf} /* {os.path.basename(path)} in Sources */,")
w("			);")
w("			runOnlyForDeploymentPostprocessing = 0;")
w("		};")
w(f"		{test_sources_phase} /* Sources */ = {{")
w("			isa = PBXSourcesBuildPhase;")
w("			buildActionMask = 2147483647;")
w("			files = (")
for path in TEST_SOURCES:
    bf = build_file(path, "test")
    w(f"				{bf} /* {os.path.basename(path)} in Sources */,")
w("			);")
w("			runOnlyForDeploymentPostprocessing = 0;")
w("		};")
w("/* End PBXSourcesBuildPhase section */")

# PBXContainerItemProxy + PBXTargetDependency
container_proxy = uid("container-proxy")
w("")
w("/* Begin PBXContainerItemProxy section */")
w(f"		{container_proxy} /* PBXContainerItemProxy */ = {{")
w("			isa = PBXContainerItemProxy;")
w(f"			containerPortal = {project_object} /* Project object */;")
w("			proxyType = 1;")
w(f"			remoteGlobalIDString = {native_target_app};")
w("			remoteInfo = PlaneID;")
w("		};")
w("/* End PBXContainerItemProxy section */")
w("")
w("/* Begin PBXTargetDependency section */")
w(f"		{dep_uuid} /* PBXTargetDependency */ = {{")
w("			isa = PBXTargetDependency;")
w(f"			target = {native_target_app} /* PlaneID */;")
w(f"			targetProxy = {container_proxy} /* PBXContainerItemProxy */;")
w("		};")
w("/* End PBXTargetDependency section */")

# XCBuildConfiguration
w("")
w("/* Begin XCBuildConfiguration section */")

def app_build_settings(debug: bool) -> str:
    s = []
    s.append("				ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;")
    s.append("				ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;")
    s.append("				CODE_SIGN_STYLE = Automatic;")
    s.append("				CURRENT_PROJECT_VERSION = 1;")
    s.append("				DEVELOPMENT_TEAM = \"\";")
    s.append("				ENABLE_PREVIEWS = YES;")
    if debug:
        s.append("				ENABLE_TESTABILITY = YES;")
    s.append("				GENERATE_INFOPLIST_FILE = NO;")
    s.append(f"				INFOPLIST_FILE = PlaneID/Info.plist;")
    s.append("				IPHONEOS_DEPLOYMENT_TARGET = 16.0;")
    s.append("				LD_RUNPATH_SEARCH_PATHS = (")
    s.append("					\"$(inherited)\",")
    s.append("					\"@executable_path/Frameworks\",")
    s.append("				);")
    s.append("				MARKETING_VERSION = 1.0;")
    s.append(f"				PRODUCT_BUNDLE_IDENTIFIER = app.planeid.PlaneID;")
    s.append("				PRODUCT_NAME = \"$(TARGET_NAME)\";")
    s.append("				SDKROOT = iphoneos;")
    s.append("				SUPPORTED_PLATFORMS = \"iphoneos iphonesimulator\";")
    s.append("				SWIFT_EMIT_LOC_STRINGS = YES;")
    s.append("				SWIFT_VERSION = 5.0;")
    s.append("				TARGETED_DEVICE_FAMILY = \"1\";")
    if not debug:
        s.append("				VALIDATE_PRODUCT = YES;")
    return "\n".join(s)

def test_build_settings(debug: bool) -> str:
    s = []
    s.append("				BUNDLE_LOADER = \"$(TEST_HOST)\";")
    s.append("				CODE_SIGN_STYLE = Automatic;")
    s.append("				CURRENT_PROJECT_VERSION = 1;")
    s.append("				DEVELOPMENT_TEAM = \"\";")
    s.append("				GENERATE_INFOPLIST_FILE = YES;")
    s.append("				IPHONEOS_DEPLOYMENT_TARGET = 16.0;")
    s.append("				MARKETING_VERSION = 1.0;")
    s.append(f"				PRODUCT_BUNDLE_IDENTIFIER = app.planeid.PlaneIDTests;")
    s.append("				PRODUCT_NAME = \"$(TARGET_NAME)\";")
    s.append("				SDKROOT = iphoneos;")
    s.append("				SUPPORTED_PLATFORMS = \"iphoneos iphonesimulator\";")
    s.append("				SWIFT_EMIT_LOC_STRINGS = NO;")
    s.append("				SWIFT_VERSION = 5.0;")
    s.append("				TARGETED_DEVICE_FAMILY = \"1\";")
    s.append(f"				TEST_HOST = \"$(BUILT_PRODUCTS_DIR)/PlaneID.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/PlaneID\";")
    if not debug:
        s.append("				VALIDATE_PRODUCT = YES;")
    return "\n".join(s)

def project_build_settings(debug: bool) -> str:
    opt = "0" if debug else "3"
    s = []
    s.append("				ALWAYS_SEARCH_USER_PATHS = NO;")
    s.append("				CLANG_ENABLE_MODULES = YES;")
    s.append("				CLANG_ENABLE_OBJC_ARC = YES;")
    s.append("				COPY_PHASE_STRIP = NO;")
    s.append("				DEBUG_INFORMATION_FORMAT = dwarf;")
    s.append(f"				GCC_OPTIMIZATION_LEVEL = {opt};")
    s.append("				IPHONEOS_DEPLOYMENT_TARGET = 16.0;")
    s.append("				ONLY_ACTIVE_ARCH = YES;")
    s.append(f"				SWIFT_OPTIMIZATION_LEVEL = \"-{'Onone' if debug else 'O'}\";")
    if debug:
        s.append("				SWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG;")
    return "\n".join(s)

w(f"		{project_debug_config} /* Debug */ = {{")
w("			isa = XCBuildConfiguration;")
w("			buildSettings = {")
w(project_build_settings(True))
w("			};")
w("			name = Debug;")
w("		};")
w(f"		{project_release_config} /* Release */ = {{")
w("			isa = XCBuildConfiguration;")
w("			buildSettings = {")
w(project_build_settings(False))
w("			};")
w("			name = Release;")
w("		};")
w(f"		{app_debug_config} /* Debug */ = {{")
w("			isa = XCBuildConfiguration;")
w("			buildSettings = {")
w(app_build_settings(True))
w("			};")
w("			name = Debug;")
w("		};")
w(f"		{app_release_config} /* Release */ = {{")
w("			isa = XCBuildConfiguration;")
w("			buildSettings = {")
w(app_build_settings(False))
w("			};")
w("			name = Release;")
w("		};")
w(f"		{test_debug_config} /* Debug */ = {{")
w("			isa = XCBuildConfiguration;")
w("			buildSettings = {")
w(test_build_settings(True))
w("			};")
w("			name = Debug;")
w("		};")
w(f"		{test_release_config} /* Release */ = {{")
w("			isa = XCBuildConfiguration;")
w("			buildSettings = {")
w(test_build_settings(False))
w("			};")
w("			name = Release;")
w("		};")
w("/* End XCBuildConfiguration section */")

# XCConfigurationList
w("")
w("/* Begin XCConfigurationList section */")
w(f"		{project_config_list} /* Build configuration list for PBXProject \"PlaneID\" */ = {{")
w("			isa = XCConfigurationList;")
w("			buildConfigurations = (")
w(f"				{project_debug_config} /* Debug */,")
w(f"				{project_release_config} /* Release */,")
w("			);")
w("			defaultConfigurationIsVisible = 0;")
w("			defaultConfigurationName = Release;")
w("		};")
w(f"		{app_target_config_list} /* Build configuration list for PBXNativeTarget \"PlaneID\" */ = {{")
w("			isa = XCConfigurationList;")
w("			buildConfigurations = (")
w(f"				{app_debug_config} /* Debug */,")
w(f"				{app_release_config} /* Release */,")
w("			);")
w("			defaultConfigurationIsVisible = 0;")
w("			defaultConfigurationName = Release;")
w("		};")
w(f"		{test_target_config_list} /* Build configuration list for PBXNativeTarget \"PlaneIDTests\" */ = {{")
w("			isa = XCConfigurationList;")
w("			buildConfigurations = (")
w(f"				{test_debug_config} /* Debug */,")
w(f"				{test_release_config} /* Release */,")
w("			);")
w("			defaultConfigurationIsVisible = 0;")
w("			defaultConfigurationName = Release;")
w("		};")
w("/* End XCConfigurationList section */")

w("	};")
w(f"	rootObject = {project_object} /* Project object */;")
w("}")

os.makedirs(PROJECT_DIR, exist_ok=True)
with open(PBXPROJ, "w") as f:
    f.write("\n".join(lines) + "\n")

print(f"Generated {PBXPROJ}")
print(f"APP_TARGET_UUID={APP_TARGET_UUID}")
print(f"TEST_TARGET_UUID={TEST_TARGET_UUID}")
