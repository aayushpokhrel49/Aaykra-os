import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12

// Aaykra Calamares branded welcome/slideshow surface
// Matches design tokens from /usr/share/aaykra/theme/tokens.json

Item {
    id: root
    width: 800
    height: 600

    property string backgroundImage: "/usr/share/calamares/branding/aaykra/background.png"
    property string logoImage: "/usr/share/calamares/branding/aaykra/logo.png"
    property string welcomeImage: "/usr/share/calamares/branding/aaykra/welcome.png"

    property color bgColor: "#0F172A"
    property color primaryColor: "#3B82F6"
    property color secondaryColor: "#8B5CF6"
    property color accentColor: "#EC4899"
    property color textColor: "#F8FAFC"
    property color textMutedColor: "#94A3B8"
    property color borderColor: "#334155"
    property color buttonBgColor: "#3B82F6"
    property color buttonTextColor: "#FFFFFF"
    property color buttonHoverColor: "#2563EB"
    property color buttonPressedColor: "#1D4ED8"
    property color progressBgColor: "#1E293B"
    property color progressFgColor: "#3B82F6"

    property string fontFamily: "Inter"
    property int fontSize: 10
    property int headingSize: 18
    property int titleSize: 24

    // Background
    Rectangle {
        anchors.fill: parent
        color: bgColor

        Image {
            anchors.fill: parent
            source: backgroundImage
            fillMode: Image.PreserveAspectCrop
            opacity: 1.0
        }
    }

    // Main content area
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 48
        spacing: 24

        // Logo and title
        RowLayout {
            Layout.alignment: Qt.AlignHCenter | Qt.AlignTop
            spacing: 16

            Image {
                source: logoImage
                Layout.preferredWidth: 64
                Layout.preferredHeight: 64
            }

            ColumnLayout {
                Label {
                    text: "Aaykra"
                    font.family: fontFamily
                    font.pixelSize: titleSize
                    font.bold: true
                    color: textColor
                }
                Label {
                    text: "1.0 Aurora"
                    font.family: fontFamily
                    font.pixelSize: headingSize
                    color: textMutedColor
                }
            }
        }

        // Slideshow or content
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter

            // Slideshow images
            Image {
                id: slideshowImage
                anchors.centerIn: parent
                fillMode: Image.PreserveAspectFit
                source: "/usr/share/calamares/branding/aaykra/slide-01.jpg"
                Behavior on source {
                    PropertyAnimation { duration: 500 }
                }
            }
        }

        // Progress bar (shown during install)
        Rectangle {
            id: progressBg
            Layout.fillWidth: true
            Layout.preferredHeight: 6
            Layout.alignment: Qt.AlignBottom
            color: progressBgColor
            radius: 3
            visible: false

            Rectangle {
                id: progressFg
                height: parent.height
                width: 0
                color: progressFgColor
                radius: 3
            }
        }

        // Buttons
        RowLayout {
            Layout.alignment: Qt.AlignRight | Qt.AlignBottom
            spacing: 12

            Button {
                id: backButton
                Layout.preferredWidth: 120
                Layout.preferredHeight: 40
                text: "Back"
                font.family: fontFamily
                font.pixelSize: fontSize
                enabled: false
                onClicked: {
                    // Navigation handled by Calamares core
                }
                background: Rectangle {
                    color: borderColor
                    radius: 8
                    border.color: borderColor
                    border.width: 1
                }
                contentItem: Text {
                    text: button.text
                    font.family: fontFamily
                    font.pixelSize: fontSize
                    color: textColor
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }

            Button {
                id: nextButton
                Layout.preferredWidth: 120
                Layout.preferredHeight: 40
                text: "Next"
                font.family: fontFamily
                font.pixelSize: fontSize
                onClicked: {
                    // Navigation handled by Calamares core
                }
                background: Rectangle {
                    color: buttonBgColor
                    radius: 8
                }
                contentItem: Text {
                    text: button.text
                    font.family: fontFamily
                    font.pixelSize: fontSize
                    color: buttonTextColor
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }

            Button {
                id: installButton
                Layout.preferredWidth: 120
                Layout.preferredHeight: 40
                text: "Install"
                font.family: fontFamily
                font.pixelSize: fontSize
                visible: false
                onClicked: {
                    // Install triggered
                }
                background: Rectangle {
                    color: buttonBgColor
                    radius: 8
                }
                contentItem: Text {
                    text: button.text
                    font.family: fontFamily
                    font.pixelSize: fontSize
                    color: buttonTextColor
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }
    }
}