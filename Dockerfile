FROM dhi.io/flyway:12-debian13@sha256:295b5e3f0615d9e493bb0eb395b2411d4e946ad0a6968856b9bafd47814e6c12

USER 0:0
COPY --chown=0:0 --chmod=0444 sql/ /usr/share/flyway/sql/
# Remove unused MSSQL JDBC driver (flagged as CVE-2025-59250 by Trivy) and lock down
# only the top-level /usr/share/flyway directories owned by 65532 so OverlayFS does not
# copy up the read-only root-owned /usr/share/flyway/lib JAR layer.
RUN rm -f /usr/share/flyway/lib/mssql-jdbc-*.jar \
    && chown 0:0 /usr/share/flyway /usr/share/flyway/sql /usr/share/flyway/conf /usr/share/flyway/jars /usr/share/flyway/drivers \
    && chmod a-st,a=rx /usr/share/flyway /usr/share/flyway/sql /usr/share/flyway/conf /usr/share/flyway/jars /usr/share/flyway/drivers

USER 65532:65532

ENTRYPOINT ["flyway", "migrate", "-locations=filesystem:/usr/share/flyway/sql", "-connectRetries=5"]
