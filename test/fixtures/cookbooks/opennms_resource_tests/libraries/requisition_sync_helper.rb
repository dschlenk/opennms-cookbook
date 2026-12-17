# frozen_string_literal: true

require 'net/http'
require 'rexml/document'
require 'time'
require 'uri'

module OpennmsResourceTests
  module RequisitionSyncHelper
    # Poll OpenNMS REST endpoints until Provisiond finishes importing the
    # requisition triggered by `sync opennms_import <foreign_source>`.
    def wait_for_requisition_sync(foreign_source, timeout: 60, after_resource: nil, resync: false, absent_ips: [], absent_services: [])
      port = node.dig('opennms', 'properties', 'jetty', 'port') || 8980
      admin_user = 'admin'
      admin_pass = node.dig('opennms', 'users', 'admin', 'password') || 'admin'
      encoded_fs = URI.encode_uri_component(foreign_source)
      req_uri = URI.parse("http://localhost:#{port}/opennms/rest/requisitions/#{encoded_fs}")
      import_uri = URI.parse("http://localhost:#{port}/opennms/rest/requisitions/#{encoded_fs}/import")
      nodes_uri = URI.parse("http://localhost:#{port}/opennms/rest/nodes?foreignSource=#{encoded_fs}&limit=0")
      target_resource = after_resource || "http_request[sync opennms_import #{foreign_source}]"

      ruby_block "wait for #{foreign_source} requisition sync" do
        block do
          deadline = Time.now + timeout

          if resync
            # Wait for the initial pre-DELETE import to provision the nodes first,
            # then trigger a fresh import so Provisiond deploys the post-DELETE requisition.
            OpennmsResourceTests::RequisitionSyncHelper.wait_for_sync_converged(
              req_uri, nodes_uri, admin_user, admin_pass, foreign_source, deadline, timeout
            )
            OpennmsResourceTests::RequisitionSyncHelper.trigger_requisition_import(import_uri, admin_user, admin_pass)
          end

          OpennmsResourceTests::RequisitionSyncHelper.wait_for_sync_converged(
            req_uri, nodes_uri, admin_user, admin_pass, foreign_source, deadline, timeout,
            absent_ips: absent_ips, absent_services: absent_services
          )
          sleep 2
        end
        action :nothing
        subscribes :run, target_resource, :delayed
      end
    end

    def self.wait_for_sync_converged(req_uri, nodes_uri, user, pass, foreign_source, deadline, timeout, absent_ips: [], absent_services: [])
      sleep 2
      loop do
        req_doc = fetch_xml(req_uri, user, pass)
        expected_ids = req_doc ? req_doc.get_elements('/model-import/node').map { |n| n.attributes['foreign-id'] }.compact : []
        req_ips = req_doc ? req_doc.get_elements('/model-import/node/interface').map { |i| i.attributes['ip-addr'] }.compact : []
        req_svcs = req_doc ? req_doc.get_elements('/model-import/node/interface/monitored-service').map { |s| s.attributes['service-name'] }.compact : []

        nodes_doc = fetch_xml(nodes_uri, user, pass)
        provisioned_ids = nodes_doc ? nodes_doc.get_elements('/nodes/node').map { |n| n.attributes['foreignId'] }.compact : []

        nodes_match = (expected_ids - provisioned_ids).empty?
        ips_clean = (req_ips & absent_ips).empty?
        svcs_clean = (req_svcs & absent_services).empty?

        return true if nodes_match && ips_clean && svcs_clean

        if Time.now >= deadline
          raise "Timed out after #{timeout}s waiting for #{foreign_source} sync " \
                "(expected_ids=#{expected_ids.inspect}, provisioned_ids=#{provisioned_ids.inspect}, " \
                "req_ips=#{req_ips.inspect}, req_svcs=#{req_svcs.inspect})"
        end

        sleep 2
      end
    end

    def self.trigger_requisition_import(uri, user, pass)
      req = Net::HTTP::Put.new(uri)
      req.basic_auth(user, pass)
      req['Content-Type'] = 'application/xml'
      res = Net::HTTP.start(uri.hostname, uri.port) { |http| http.request(req) }
      raise "Failed to trigger requisition import (#{uri}): HTTP #{res.code}" if res.code.to_i >= 400
      res
    end

    def self.fetch_xml(uri, user, pass)
      req = Net::HTTP::Get.new(uri)
      req.basic_auth(user, pass)
      res = Net::HTTP.start(uri.hostname, uri.port) { |http| http.request(req) }
      return unless res.code.to_i == 200

      REXML::Document.new(res.body)
    rescue StandardError
      nil
    end
  end
end

Chef::DSL::Recipe.send(:include, OpennmsResourceTests::RequisitionSyncHelper)
