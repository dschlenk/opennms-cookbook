name 'meridian'
default_source :supermarket
run_list 'opennms::postgres', 'openjdk17', 'zk', 'kafka_default', 'meridian::default', 'opennms_resource_tests::sample'
cookbook 'kafka_default', path: '../test/fixtures/cookbooks/kafka_default'
cookbook 'meridian', path: '../test/fixtures/cookbooks/meridian'
cookbook 'opennms', path: '../'
cookbook 'openjdk17', path: '../test/fixtures/cookbooks/openjdk17'
cookbook 'opennms_resource_tests', path: '../test/fixtures/cookbooks/opennms_resource_tests'
cookbook 'zk', path: '../test/fixtures/cookbooks/zk'
