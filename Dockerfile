FROM dhi.io/flyway:12-debian13@sha256:295b5e3f0615d9e493bb0eb395b2411d4e946ad0a6968856b9bafd47814e6c12 AS flyway

USER 0:0
COPY --chown=0:0 --chmod=0444 sql/ /usr/share/flyway/sql/
# Remove unused MSSQL JDBC driver (previously flagged as CVE-2025-59250 by Trivy) before copying
# into the runtime stage, and ensure any nested SQL subdirectories remain traversable (a+rX) while files stay 0444.
RUN rm -f /usr/share/flyway/lib/mssql-jdbc-*.jar \
    && chmod -R a+rX /usr/share/flyway/sql

# Run Flyway directly on a minimal hardened JRE image (no shell, no OpenSSL, no package manager).
# COPY --from creates the destination directory root-owned 0755; copied nested
# directories stay 0555 and SQL files stay 0444 (none writable by UID 65532).
FROM dhi.io/eclipse-temurin:27-alpine3.23@sha256:8c814b88f615a3a7e1400029a4cbc4caba03d912ff47aa000e48ccc9c247a223

COPY --from=flyway --chown=0:0 /usr/share/flyway/lib/ /usr/share/flyway/lib/
COPY --from=flyway --chown=0:0 /usr/share/flyway/sql/ /usr/share/flyway/sql/

USER 65532:65532

ENTRYPOINT ["java", "-cp", "/usr/share/flyway/lib/flyway/*:/usr/share/flyway/lib/*", "org.flywaydb.commandline.Main", "migrate", "-locations=filesystem:/usr/share/flyway/sql", "-connectRetries=5"]
