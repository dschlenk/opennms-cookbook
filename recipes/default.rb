#
# Cookbook:: opennms
# Recipe:: default
#
# Copyright:: 2014-2024, ConvergeOne Holdings Corp.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#

# refuse to do anything if version not supported by cookbook
if !node['opennms']['upgrade'] && upgrade.upgrade?
  Chef::Log.warn('The current version does not match the configured version, but upgrades are disabled.')
  return
elsif (node['opennms']['package'].eql?('opennms') && node['opennms']['version'].to_i != 36) || (node['opennms']['package'].eql?('meridian') && node['opennms']['version'].to_i != 2026)
  Chef::Log.warn("OpenNMS#{node['opennms']['package'].eql?('meridian') ? ' Meridian' : ''} version #{node['opennms']['version']} is not supported by this version of the opennms cookbook.")
  raise Chef::Exceptions::ValidationFailed, "OpenNMS#{node['opennms']['package'].eql?('meridian') ? ' Meridian' : ''} version #{node['opennms']['version']} is not supported by this version of the opennms cookbook."
end

%w(addressable).each do |g|
  chef_gem g
end

node.run_state['opennms'] = Mash.new

fqdn = node['fqdn']
fqdn ||= node['hostname']
fqdn ||= 'localhost'

hostname fqdn if node['opennms']['manage_hostname'] && !fqdn.nil?

onms_home = node['opennms']['conf']['home']
onms_home ||= '/opt/opennms'

include_recipe 'opennms::packages'
include_recipe 'opennms::send_events'

if node['opennms']['jre_path'].nil?
  execute 'runjava' do
    user node['opennms']['username']
    cwd onms_home
    command "#{onms_home}/bin/runjava -s"
  end
else
  execute 'runjava' do
    user node['opennms']['username']
    cwd onms_home
    command "#{onms_home}/bin/runjava -S #{node['opennms']['jre_path']}"
  end
end

directory '/etc/systemd/system/opennms.service.d' do
  owner node['opennms']['username']
  group node['opennms']['groupname']
  mode '755'
end

start_timeout = node['opennms']['conf']['env']['START_TIMEOUT'].to_i * 10 + 30
file '/etc/systemd/system/opennms.service.d/timeout.conf' do
  owner 'root'
  group 'root'
  mode '644'
  content "[Service]\nTimeoutSec=#{start_timeout}"
  notifies :run, 'execute[reload systemd]', :immediately
end

# configure offline resources before we install/start to minimize need for restarts after initial install
include_recipe 'opennms::rrdtool' if node['opennms']['rrdtool']['enabled']
include_recipe 'opennms::kafka_producer' if node['opennms']['kafka']['producer']['enabled']
include_recipe 'opennms::base_templates'
include_recipe 'opennms::templates'
include_recipe 'opennms::default_resources'

execute 'install' do
  cwd onms_home
  user node['opennms']['username']
  creates "#{onms_home}/etc/configured"
  command "#{onms_home}/bin/install -dis"
end

service 'opennms' do
  timeout start_timeout
  supports status: true, restart: true
  action node['opennms']['service_actions']
end

node.run_state['opennms_restart'] = false
ruby_block 'MARK_OPENNMS_RESTART' do
  block do
    Chef::Log.debug('Marking OpenNMS service for restart')
    Chef.run_context.node.run_state['opennms_restart'] = true
  end
  action :nothing
end

ruby_block 'DELAYED_OPENNMS_RESTART' do
  action :nothing
  delayed_action :run
  notifies :restart, 'service[opennms]'
  only_if do
    Chef::Log.warn("do I need to restart? #{node.run_state['opennms_restart']}")
    node.run_state['opennms_restart']
  end
  block do
    Chef::Log.debug "Sending double-delayed OpenNMS restart with opennms_restart ? #{node.run_state['opennms_restart']}"
  end
end

execute 'reload systemd' do
  action :nothing
  command '/usr/bin/systemctl daemon-reload'
end

include_recipe 'opennms::adminpw'
