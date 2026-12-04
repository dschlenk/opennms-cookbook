module Opennms
  module Cookbook
    module PollOutageTemplate
      def poll_outage_resource_init
        poll_outage_resource_create unless poll_outage_resource_exist?
      end

      def poll_outage_resource
        return unless poll_outage_resource_exist?
        find_resource!(:template, "#{onms_etc}/poll-outages.xml")
      end

      def ro_poll_outage_resource_init
        ro_poll_outage_resource_create unless ro_poll_outage_resource_exist?
      end

      def ro_poll_outage_resource
        return unless ro_poll_outage_resource_exist?
        find_resource(:template, "RO #{onms_etc}/poll-outages.xml")
      end

      private

      def poll_outage_resource_exist?
        !find_resource(:template, "#{onms_etc}/poll-outages.xml").nil?
      rescue Chef::Exceptions::ResourceNotFound
        false
      end

      def poll_outage_resource_create
        file = Opennms::Cookbook::PollOutageConfigFile.new
        file.read!("#{onms_etc}/poll-outages.xml")
        with_run_context(:root) do
          declare_resource(:template, "#{onms_etc}/poll-outages.xml") do
            cookbook 'opennms'
            source 'poll-outages.xml.erb'
            owner node['opennms']['username']
            group node['opennms']['groupname']
            mode '0664'
            variables(
              poll_outages: file.poll_outages
            )
            action :nothing
            delayed_action :create
          end
        end
      end

      def ro_poll_outage_resource_exist?
        !find_resource(:template, "RO #{onms_etc}/poll-outages.xml").nil?
      rescue Chef::Exceptions::ResourceNotFound
        false
      end

      def ro_poll_outage_resource_create
        file = Opennms::Cookbook::PollOutageConfigFile.new
        file.read!("#{onms_etc}/poll-outages.xml")
        with_run_context(:root) do
          declare_resource(:template, "RO #{onms_etc}/poll-outages.xml") do
            cookbook 'opennms'
            source 'poll-outages.xml.erb'
            owner node['opennms']['username']
            group node['opennms']['groupname']
            mode '0664'
            variables(
              poll_outages: file.poll_outages
            )
            action :nothing
            delayed_action :nothing
          end
        end
      end
    end

    class PollOutageConfigFile
      include Opennms::XmlHelper
      attr_reader :poll_outages

      def initialize
        @poll_outages = {}
      end

      def read!(file = 'poll-outages.xml')
        return unless ::File.exist?(file)
        doc = xmldoc_from_file(file)
        doc.each_element('/outages/outage') do |outage|
          type = outage.attributes['type']
          times = []
          outage.each_element('time') do |time|
            t = {}
            t['id'] = time.attributes['id'] unless time.attributes['id'].nil?
            t['day'] = time.attributes['day'] unless time.attributes['day'].nil?
            t['begins'] = time.attributes['begins']
            t['ends'] = time.attributes['ends']
            times << t
          end
          interfaces = []
          outage.each_element('interface') do |interface|
            interfaces << interface.attributes['address']
          end
          nodes = []
          outage.each_element('node') do |node|
            nodes << node.attributes['id'].to_i
          end
          @poll_outages[outage.attributes['name']] = {
            type: type,
            times: times,
            interfaces: interfaces,
            nodes: nodes,
          }
        end
      end
    end
  end
end
