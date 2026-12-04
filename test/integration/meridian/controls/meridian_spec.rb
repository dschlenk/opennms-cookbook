control 'packages' do
  %w(meridian-core meridian-webapp-jetty).each do |p|
    describe package(p) do
      it { should be_installed }
      its('version') { should eq '2025.0.12-1' }
    end
  end
  %w(rrdtool jrrd2).each do
    describe package('rrdtool') do
      it { should be_installed }
    end
  end
end

control 'rrdtool' do
  describe file('/opt/opennms/etc/opennms.properties.d/store_by_group.properties') do
    it { should exist }
    its('owner') { should eq 'opennms' }
    its('group') { should eq 'opennms' }
    its('mode') { should cmp '0600' }
    its('content') { should match(/^org\.opennms\.rrd\.storeByGroup=true$/) }
  end

  describe file('/opt/opennms/etc/rrd-configuration.properties') do
    it { should exist }
    its('owner') { should eq 'opennms' }
    its('group') { should eq 'opennms' }
    its('mode') { should cmp '0664' }
    its('content') { should match(/^#org\.opennms\.rrd\.strategyClass=org\.opennms\.netmgt\.rrd\.rrdtool\.MultithreadedJniRrdStrategy$/) }
    its('content') { should match(%r{^#org\.opennms\.rrd\.interfaceJar=/usr/share/java/jrrd2.jar$}) }
    its('content') { should match(%r{^#opennms\.library\.jrrd2=/usr/lib64/libjrrd2\.so$}) }
  end
end

control 'scv' do
  describe command('/opt/opennms/bin/scvcli --password=ulf list') do
    its('exit_status') { should_not eq 0 }
  end

  describe command('/opt/opennms/bin/scvcli --password=ulfulfulfulf list') do
    its('exit_status') { should_not eq 0 }
  end

  describe command('/opt/opennms/bin/scvcli --password=ulfulfulfulfulf list') do
    its('exit_status') { should_not eq 0 }
  end

  describe command('/opt/opennms/bin/scvcli list') do
    its('exit_status') { should eq 0 }
  end

  describe http('http://localhost:8980/opennms/rest/users/admin', 'auth': { 'user': 'admin', 'pass': 'admin' }) do
    its('status') { should eq 200 }
  end

  describe http('http://localhost:8980/opennms/rest/users/admin', 'auth': { 'user': 'admin', 'pass': 'foobar' }) do
    its('status') { should eq 401 }
  end
end

control 'user jimmy' do
  describe opennms_user('jimmy', 1247, 'jimmy:abc123') do
    it { should exist }
    its('full_name') { should eq 'Jimmy John' }
    its('user_comments') { should eq 'Sandwiches' }
    its('password_salt') { should eq true }
    its('duty_schedules') { should eq %w(Mo1-300 TuWe301-2359) }
    its('roles') { should eq %w(ROLE_ADMIN ROLE_ASSET_EDITOR ROLE_FILESYSTEM_EDITOR ROLE_DELEGATE ROLE_DEVICE_CONFIG_BACKUP ROLE_JMX ROLE_MINION ROLE_READONLY ROLE_USER ROLE_DASHBOARD ROLE_REST ROLE_RTC ROLE_MOBILE ROLE_FLOW_MANAGER ROLE_REPORT_DESIGNER ROLE_PROVISION) }
  end

  # retrieve data using account created
  describe http('http://127.0.0.1:8980/opennms/rest/users/jimmy', auth: { user: 'jimmy', pass: 'abc123' }, headers: { 'Accept' => 'application/json' }) do
    its('status') { should cmp 200 }
  end
end

control 'user johnny' do
  # minimal
  describe opennms_user('johnny', 1247, 'jimmy:abc123') do
    it { should exist }
  end
end

control 'foreign_source' do
  describe foreign_source('saucy-source', 1247) do
    it { should exist }
    its('scan_interval') { should eq '1w' }
  end
  describe foreign_source('dry-source', 1247) do
    it { should exist }
    its('scan_interval') { should eq '1d' }
  end
end

control 'import_node_interface_service' do
  describe import_node_interface_service('ICMP', '72.72.72.74', 'dry-source', 'svcNodeId', 1247) do
    it { should exist }
    its('categories') { should eq %w(Servers Test) }
    its('meta_data') { should eq([{ 'context' => 'foo', 'key' => 'bar', 'value' => 'baz' }, { 'context' => 'foofoo', 'key' => 'barbar', 'value' => 'bazbaz' }]) }
  end
end

control 'plugins' do
  %w(plugin-protocol-nsclient plugin-provisioning-snmp-hardware-inventory plugin-provisioning-snmp-asset plugin-northbounder-jms).each do |p|
    describe package("meridian-#{p}") do
      it { should be_installed }
      its('version') { should eq '2025.0.12-1' }
    end
  end
end

control 'policy' do
  describe foreign_source('policy-source', 1247) do
    it { should exist }
  end

  describe policy('Production Category', 'policy-source', 1247) do
    it { should exist }
    its('class_name') { should eq 'org.opennms.netmgt.provision.persist.policies.NodeCategorySettingPolicy' }
    its('parameters') { should eq 'category' => 'Test', 'matchBehavior' => 'ALL_PARAMETERS' }
  end

  describe foreign_source('another-source', 1247) do
    it { should exist }
  end
end

control 'service_detector' do
  describe service_detector('Router', 'another-source', 1247) do
    it { should exist }
    its('class_name') { should eq 'org.opennms.netmgt.provision.detector.snmp.SnmpDetector' }
    its('parameters') { should eq 'vbname' => '.1.3.6.1.2.1.4.1.0', 'vbvalue' => '1', 'port' => '161', 'retries' => '3', 'timeout' => '5000' }
  end

  describe service_detector('ICMP', 'another-source', 1247) do
    it { should exist }
    its('class_name') { should eq 'org.opennms.netmgt.provision.detector.icmp.IcmpDetector' }
  end

  describe service_detector('ICMP', 'another-source', 1247) do
    it { should exist }
    its('parameters') { should eq 'ipMatch' => '127.0.0.1', 'timeout' => '12000' }
  end

  describe service_detector('I C M P', 'another-source', 1247) do
    it { should exist }
    its('parameters') { should eq 'ipMatch' => '127.0.0.1', 'timeout' => '12000' }
  end
end

control 'user' do
  describe opennms_user('jimmy', 1247, 'jimmy:abc123') do
    it { should exist }
    its('full_name') { should eq 'Jimmy John' }
    its('user_comments') { should eq 'Sandwiches' }
    its('password_salt') { should eq true }
    its('duty_schedules') { should eq %w(Mo1-300 TuWe301-2359) }
    its('roles') { should eq %w(ROLE_ADMIN ROLE_ASSET_EDITOR ROLE_FILESYSTEM_EDITOR ROLE_DELEGATE ROLE_DEVICE_CONFIG_BACKUP ROLE_JMX ROLE_MINION ROLE_READONLY ROLE_USER ROLE_DASHBOARD ROLE_REST ROLE_RTC ROLE_MOBILE ROLE_FLOW_MANAGER ROLE_REPORT_DESIGNER ROLE_PROVISION) }
  end

  # retrieve data using account created
  describe http('http://127.0.0.1:8980/opennms/rest/users/jimmy', auth: { user: 'jimmy', pass: 'abc123' }, headers: { 'Accept' => 'application/json' }) do
    its('status') { should cmp 200 }
  end

  # minimal
  describe opennms_user('johnny', 1247, 'jimmy:abc123') do
    it { should exist }
  end
end

describe service('opennms') do
  it { should be_enabled }
  it { should be_installed }
  it { should be_running }
end
