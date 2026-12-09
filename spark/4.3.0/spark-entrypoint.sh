#!/usr/bin/env bash
#
# Configures Spark from the environment a kopernik.us cluster app gives its containers, then hands over to the
# Hadoop entry point beside it, which configures HDFS and YARN the same way and runs the daemon named in the
# arguments.
#
# Spark's defaults reach spark-defaults.conf through the upstream image's own conversion of variables: a
# SPARK-DEFAULTS.PROPERTIES_<property> variable is written into spark-defaults.properties in the Hadoop
# configuration directory, which the Dockerfile links spark-defaults.conf to, as Java properties Spark reads.
#
# Each value is composed only when the cluster did not state it, so anything here can be overridden through
# runtimeProps.env or a container's own env without this script putting it back. The settings are passed through env
# rather than exported, as the Hadoop entry point passes its own, because their names are not names a shell can
# export; that entry point leaves a name it finds in its environment alone, so what is set here stays set.
set -euo pipefail

settings=()

# Adds one NAME=VALUE setting, unless the environment already holds that name.
add_setting() {
    local assignment="$1"
    local name="${assignment%%=*}"
    # printenv reads names the shell cannot, which is every name Spark and Hadoop use here.
    if printenv "$name" >/dev/null 2>&1; then
        return
    fi
    settings+=("$assignment")
}

masters="${K_US_MASTER_HOSTS:-}"
master="${masters%%,*}"
if [ -z "$master" ]; then
    echo "K_US_MASTER_HOSTS is empty: this image runs as a kopernik.us cluster app, which names the" \
        "cluster's master nodes to every container" >&2
    exit 1
fi

# A job is submitted to YARN, whose resource manager is on the first master, as is the namenode keeping the event
# logs the history server reads.
add_setting "SPARK-DEFAULTS.PROPERTIES_spark.master=yarn"
add_setting "SPARK-DEFAULTS.PROPERTIES_spark.eventLog.enabled=true"
add_setting "SPARK-DEFAULTS.PROPERTIES_spark.eventLog.dir=hdfs://$master:8020/spark-events"
add_setting "SPARK-DEFAULTS.PROPERTIES_spark.history.fs.logDirectory=hdfs://$master:8020/spark-events"
add_setting "SPARK-DEFAULTS.PROPERTIES_spark.yarn.historyServer.address=$master:18080"

# Every node runs this image, so Spark's jars are already where an executor starts. Without this a job uploads all of
# them to HDFS before it runs, a few hundred megabytes for every submission.
add_setting "SPARK-DEFAULTS.PROPERTIES_spark.yarn.jars=local:/opt/spark/jars/*"

# Executors come and go with the work, and the shuffle service in each node manager keeps serving the shuffle files an
# executor wrote after the executor is gone, so one released while idle loses nothing the job still needs.
add_setting "SPARK-DEFAULTS.PROPERTIES_spark.dynamicAllocation.enabled=true"
add_setting "SPARK-DEFAULTS.PROPERTIES_spark.shuffle.service.enabled=true"
add_setting "YARN-SITE.XML_yarn.nodemanager.aux-services=mapreduce_shuffle,spark_shuffle"
add_setting "YARN-SITE.XML_yarn.nodemanager.aux-services.spark_shuffle.class=org.apache.spark.network.yarn.YarnShuffleService"

# A notebook's session runs one executor filling each core node, which YARN refuses past its largest allocation, by
# default 8GB and 4 processors. Above any machine's size, the largest node manager is the limit instead.
add_setting "YARN-SITE.XML_yarn.scheduler.maximum-allocation-mb=1048576"
add_setting "YARN-SITE.XML_yarn.scheduler.maximum-allocation-vcores=1024"

# A path of s3:// is read through S3A as one of s3a:// is, as on EMR, so a job written for either runs on both.
add_setting "CORE-SITE.XML_fs.s3.impl=org.apache.hadoop.fs.s3a.S3AFileSystem"
add_setting "CORE-SITE.XML_fs.AbstractFileSystem.s3.impl=org.apache.hadoop.fs.s3a.S3A"

# The buckets the cluster was granted, as <bucket>=<key>=<endpoint> entries, with the numbered keys they name and the
# signing region they share. Each is configured as a bucket of its own, with its own key, since a provider may serve
# buckets of one region from several endpoints and the buckets may be reached by different keys, and so that a bucket
# the cluster was not granted, such as a public one elsewhere, is still read as S3A reads any. Key 0 is no key: the
# machine runs with a role reaching the bucket, as on AWS, whose credentials S3A reads from the instance metadata.
if [ -n "${K_US_S3_BUCKETS:-}" ]; then
    if [ -z "${K_US_S3_REGION:-}" ]; then
        echo "K_US_S3_BUCKETS names buckets, but K_US_S3_REGION is empty: a cluster granted buckets is given" \
            "their region as well" >&2
        exit 1
    fi
    IFS=, read -r -a granted <<<"$K_US_S3_BUCKETS"
    for entry in "${granted[@]}"; do
        bucket="${entry%%=*}"
        rest="${entry#*=}"
        key="${rest%%=*}"
        endpoint="${rest#*=}"
        if [ -z "$bucket" ] || [ "$rest" = "$entry" ] || [ "$endpoint" = "$rest" ] || [ -z "$endpoint" ] ||
            ! [[ "$key" =~ ^[0-9]+$ ]]; then
            echo "K_US_S3_BUCKETS holds '$entry', which is not <bucket>=<key>=<endpoint>" >&2
            exit 1
        fi
        prefix="CORE-SITE.XML_fs.s3a.bucket.$bucket"
        add_setting "$prefix.endpoint=$endpoint"
        add_setting "$prefix.endpoint.region=$K_US_S3_REGION"
        # A bucket named with dots is not a name its endpoint's certificate covers as a host name.
        add_setting "$prefix.path.style.access=true"
        if [ "$key" = 0 ]; then
            add_setting "$prefix.aws.credentials.provider=org.apache.hadoop.fs.s3a.auth.IAMInstanceCredentialsProvider"
            continue
        fi
        access_key_id_name="K_US_S3_ACCESS_KEY_ID_$key"
        secret_access_key_name="K_US_S3_SECRET_ACCESS_KEY_$key"
        for name in "$access_key_id_name" "$secret_access_key_name"; do
            if [ -z "${!name:-}" ]; then
                echo "K_US_S3_BUCKETS reaches $bucket with key $key, but $name is empty: a cluster granted" \
                    "buckets is given their keys as well" >&2
                exit 1
            fi
        done
        add_setting "$prefix.aws.credentials.provider=org.apache.hadoop.fs.s3a.SimpleAWSCredentialsProvider"
        add_setting "$prefix.access.key=${!access_key_id_name}"
        add_setting "$prefix.secret.key=${!secret_access_key_name}"
    done
fi

exec env "${settings[@]}" /opt/kopernik/entrypoint.sh "$@"
