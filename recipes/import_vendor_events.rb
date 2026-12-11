#
# Cookbook:: opennms
# Recipe:: import_vendor_events
#
# Copyright:: 2026, ConvergeOne
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://apache.org
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#

source_dir = node['opennms']['vendor_events']['source_dir']
configured_files = node['opennms']['vendor_events']['files']

target_files = if configured_files.to_s == 'all'
                 discovered = ::Dir.glob("#{source_dir}/*.events.xml").map { |path| ::File.basename(path) }.sort
                 discovered.empty? ? node['opennms']['vendor_event_files'] : discovered
               else
                 Array(configured_files)
               end

target_files.each do |event_file|
  filename = ::File.basename(event_file)
  source_name = event_file.start_with?('events/') ? event_file : "events/#{filename}"

  opennms_eventconf source_name do
    source "file://#{source_dir}/#{filename}"
    source_type 'remote_file'
    position node['opennms']['vendor_events']['position']
    action :create_if_missing
  end
end
