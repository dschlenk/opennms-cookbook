default['opennms']['properties']['jetty']['https_port'] = 8443
default['opennms']['properties']['jetty']['https_host'] = '0.0.0.0'
default['opennms']['properties']['jetty']['keystore'] = "#{node['opennms']['conf']['home']}/etc/jetty.keystore"
default['opennms']['properties']['jetty']['ks_password'] = 'changeit'
default['opennms']['properties']['jetty']['key_password'] = 'changeit'
default['opennms']['properties']['jetty']['cert_alias'] = 'opennms-jetty-certificate'
default['opennms']['plugin']['addl'] = ["#{node['opennms']['package']}-plugin-northbounder-jms"]
