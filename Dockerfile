FROM dhi.io/flyway:13-debian13@sha256:2d0a9f9405efb0e9a092cfd27f0f48349118a425a0b487235d52a5bcec0625ff AS flyway

USER 0:0
COPY --chown=0:0 --chmod=0444 sql/ /usr/share/flyway/sql/
# Remove unused MSSQL JDBC driver (previously flagged as CVE-2025-59250 by Trivy) before copying
# into the runtime stage, and ensure any nested SQL subdirectories remain traversable (a+rX) while files stay 0444.
RUN rm -f /usr/share/flyway/lib/mssql-jdbc-*.jar \
    && chmod -R a+rX /usr/share/flyway/sql

# Run Flyway directly on a minimal hardened JRE image (no shell, no OpenSSL, no package manager).
# COPY --from creates the destination directory root-owned 0755; copied nested
# directories stay 0555 and SQL files stay 0444 (none writable by UID 65532).
FROM dhi.io/eclipse-temurin:21-alpine3.23@sha256:d05ff44dc9f118eaa6e69e3240a47d902d57a5960b91a7bc81be892e012067e7

COPY --from=flyway --chown=0:0 /usr/share/flyway/lib/ /usr/share/flyway/lib/
COPY --from=flyway --chown=0:0 /usr/share/flyway/sql/ /usr/share/flyway/sql/

USER 65532:65532

ENTRYPOINT ["java", "-cp", "/usr/share/flyway/lib/flyway/*:/usr/share/flyway/lib/*", "org.flywaydb.commandline.Main", "migrate", "-locations=filesystem:/usr/share/flyway/sql", "-connectRetries=5"]
