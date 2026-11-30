# artemis-maven-template

This also includes git and replaces https://github.com/ls1intum/artemis-maven-git-docker.

Docker Container for Docker Hub

	docker build --no-cache -t artemis-maven-template .

	docker run -itd -p 80:80 --name artemis-maven-template artemis-maven-template /bin/bash

	docker exec -it artemis-maven-template /bin/bash

	java -version
	
	mvn -version
	
	git --version
	
	
### Publish to Dockerhub

	docker buildx build --no-cache -t ls1tum/artemis-maven-template:<tagname> . --push --platform=linux/arm64,linux/amd64	
	
#### Example

	docker buildx build --no-cache -t ls1tum/artemis-maven-template:java25-1 . --push --platform=linux/arm64,linux/amd64	

#### Github Action

Note that each commit will automatically lead to a new image on DockerHub using the `latest` tag.
Creating a release (with a unique tag) will automatically create a new image on DockerHub using the tag name.

#### Keep the image in sync with Artemis

`artemis-java-template/pom.xml` and `build.gradle` hold the plugins and dependencies that are cached in the image. When the Java test templates
in `src/main/resources/templates/java` of Artemis pin other versions (Ares, Guava, the static code analysis plugins, ...), every build of an
exercise downloads the difference. Artemis enforces this: `supporting_scripts/check_exercise_image_sync.py` compares the templates with these files at
the tag configured in `application.yml` on every pull request, and a nightly run builds the Java exercise templates in the published image without
network access (`supporting_scripts/verify_exercise_images_offline.py`). After a change here, create a new release (tag) and set it in `application.yml`.

#### Warm Gradle dependencies for a Maven mirror

Gradle caches dependency metadata per repository URL. A grading image prepared against Maven Central can still make checksum requests when an exercise uses Reposilite. To warm both plugin and library metadata for your installation, set `GRADLE_MIRROR_URL` to the exact public mirror URL from the exercise's `settings.gradle` and `build.gradle` when you build the image.

```sh
docker build --build-arg GRADLE_MIRROR_URL=https://reposilite.aet.cit.tum.de/releases -t artemis-java:mirror .
```

With Docker Bake, pass the same value as an environment variable. The official image workflow uses the TUM Reposilite URL. Set the GitHub repository variable `GRADLE_MIRROR_URL` to override it or to enable warming in a fork. Local builds and forks default to the standard repositories. Use a URL without credentials and dependencies suitable for redistribution in the image.

Both image variants inherit the dependency cache. The build-time init script uses the mirror first while resolving the public Java template and its static-analysis tools. At grading time, each exercise uses its own repositories, so a new plugin or library can download normally if the runner has network access. Gradle can revisit the mirror when metadata expires. To check a new dependency, run the exercise solution in a fresh container and verify each enabled phase.

#### Vulnerable transitive dependencies

Several Maven plugins and Ares bring old versions of libraries with them (e.g. `commons-beanutils`, `plexus-utils`, `snappy`, Guava). The plugins in
`pom.xml` therefore override them in their `<dependencies>`, and `dependencyManagement` (Maven) and `constraints` (Gradle) do the same for the Ares tree.
The Artemis templates carry the same overrides. `ares-resolve/pom.xml` resolves Ares the way an exercise does (only Guava and `commons-beanutils`
managed), so that the vulnerable versions Ares brings are not cached either. To check an image, scan it, e.g.
`docker run --rm -v /var/run/docker.sock:/var/run/docker.sock aquasec/trivy image --scanners vuln <image>`.
Left as they are: the Guava of the Maven distribution in the base image and the one bundled inside the Checker Framework, which only run while the image is built.

#### Gradle grading image

The same build publishes a `<tag>-gradle` variant for both architectures and registries. It adds a read-only Gradle configuration cache for the standard Artemis Java compile and test phases. Each job still compiles and tests its own submission. The public template is pinned in [gradle-grading/artemis-revision](gradle-grading/artemis-revision). Update that commit when the grading scripts or phase commands change. Image builds verify that both phases reuse their cache offline.

To build both images locally from this repository, with an Artemis checkout at the pinned revision:

```sh
python3 ../Artemis/supporting_scripts/prepare_gradle_grading_context.py .gradle-grading-context
platform=$(docker version --format '{{.Server.Os}}/{{.Server.Arch}}')
docker buildx bake --set "*.platform=$platform" --load
```

The Docker runner reads the prepared project cache at `/var/tmp/testing-dir`. The Artemis Kubernetes runner mounts a fresh workspace over `/var/tmp`, so Gradle configures the build on each submission.

The prepared context must be a new directory. Use the Gradle tag for new or updated plain Java Gradle exercises with the matching grading scripts and default repositories. Exercise titles can differ. Custom build logic and mirrors can miss the cache. Keep the general-purpose tag available for other exercises and plugins that require the configuration cache to be disabled.
