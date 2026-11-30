# java-base is the general-purpose Java image produced by the same Bake build.
FROM java-base
WORKDIR /var/tmp/testing-dir

# Prepare the two LocalCI phases from public grading scripts, without exercise sources.
RUN --network=none --mount=type=bind,from=grading-controls,target=/opt/grading \
    set -eu; \
    cp -R /opt/grading/gradle /opt/grading/gradlew /opt/grading/build.gradle /opt/grading/settings.gradle .; \
    printf '\norg.gradle.configuration-cache=true\n' >> "$HOME/.gradle/gradle.properties"; \
    sh /opt/grading/grade.sh; \
    ./gradlew --stop; \
    printf 'org.gradle.configuration-cache.read-only=true\n' >> "$HOME/.gradle/gradle.properties"; \
    sh /opt/grading/grade.sh > /tmp/grading-check.log; \
    cat /tmp/grading-check.log; \
    test "$(grep -cx 'Configuration cache entry reused.' /tmp/grading-check.log)" -eq 2; \
    ./gradlew --stop; \
    rm -rf gradlew gradle settings.gradle build.gradle build /tmp/grading-check.log
