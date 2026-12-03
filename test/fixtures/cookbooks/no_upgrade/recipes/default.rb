node.override['opennms']['repos']['vault'] = ['33.1.8']
node.override['opennms']['version'] = '33.1.8-1'
node.override['opennms']['stable'] = false
begin
  include_recipe 'opennms::default'
  raise 'Expected validation failure that did not raise'
rescue Chef::Exceptions::ValidationFailed
  Chef::Log.debug 'Expected validation failure received.'
end
