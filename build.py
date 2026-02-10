from build.ab import export
from build.c import cprogram
from build.pkg import package

package(name="sqlite3_lib", package="sqlite3")
package(name="zlib_lib", package="zlib")
package(name="tls_lib", package="openssl")

cprogram(
    name="main",
    srcs=[
        "src/globals.h",
        "src/main.m",
        "src/sqlite.h",
        "src/sqlite.m",
        "src/mailstore.h",
        "src/mailstore.m",
        "src/jmap.h",
        "src/jmap.m",
        "src/httpclientpusherdelegate.h",
        "src/httpclientpusherdelegate.m",
    ],
    deps=[".+sqlite3_lib", ".+zlib_lib", ".+tls_lib"],
)

export(name="all", items={"jmh": "+main"})
