node.override['opennms']['repos']['vault'] = ['35.0.5']
node.override['opennms']['version'] = '35.0.5-1'
node.override['opennms']['stable'] = false
begin
  include_recipe 'opennms::default'
  raise 'Expected validation failure that did not raise'
rescue Chef::Exceptions::ValidationFailed
  Chef::Log.debug 'Expected validation failure received.'
end
