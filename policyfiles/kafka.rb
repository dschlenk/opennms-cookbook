name 'kafka'
default_source :supermarket
run_list 'openjdk21', 'kafka_default', 'opennms::postgres', 'opennms', 'opennms_resource_tests::kafka'
cookbook 'kafka_default', path: '../test/fixtures/cookbooks/kafka_default'
cookbook 'opennms', path: '../'
cookbook 'openjdk21', path: '../test/fixtures/cookbooks/openjdk21'
cookbook 'opennms_resource_tests', path: '../test/fixtures/cookbooks/opennms_resource_tests'
