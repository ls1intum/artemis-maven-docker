variable "TAG" {
  default = "local"
}

group "default" {
  targets = ["java", "gradle"]
}

target "java" {
  context   = "."
  platforms = ["linux/amd64", "linux/arm64/v8"]
  tags      = ["ls1tum/artemis-maven-template:${TAG}", "ghcr.io/ls1intum/artemis-maven-docker:${TAG}"]
}

target "gradle" {
  context    = "."
  dockerfile = "gradle-grading/Dockerfile"
  contexts = {
    java-base        = "target:java"
    grading-controls = ".gradle-grading-context"
  }
  platforms = ["linux/amd64", "linux/arm64/v8"]
  tags      = ["ls1tum/artemis-maven-template:${TAG}-gradle", "ghcr.io/ls1intum/artemis-maven-docker:${TAG}-gradle"]
}
